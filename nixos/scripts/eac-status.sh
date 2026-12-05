# Verify system readiness for Easy Anti-Cheat Linux v2 (Fortnite).
# Run with sudo. Inside the EAC boot entry it checks the full measured boot
# chain, kernel lockdown/LSM/IOMMU/kexec state and TPM PCR 7 authority.
set -euo pipefail

EAC_CA="${EAC_CA:-/etc/cachyos-eac/cachyos-eac-ca.crt}"
EAC_CA_DER="${EAC_CA_DER:-/etc/cachyos-eac/cachyos-eac-ca.der}"
EAC_CA_NAME="${EAC_CA_NAME:-CachyOS EAC CA}"
ESP="${EAC_ESP:-}"
PROC_CMDLINE="${EAC_PROC_CMDLINE:-/proc/cmdline}"
PROC_CPUINFO="${EAC_PROC_CPUINFO:-/proc/cpuinfo}"
SYS_ROOT="${EAC_SYS_ROOT:-/sys}"
PROC_ROOT="${EAC_PROC_ROOT:-/proc}"

if [[ "${EAC_ALLOW_NONROOT:-0}" != "1" && "$(id -u)" -ne 0 ]]; then
  printf 'Error: run as root: sudo eac-status\n' >&2
  exit 1
fi

failed=0
warned=0
have_ca=0

ok() { printf '[ OK ] %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*"; failed=$((failed + 1)); }
warn() { printf '[WARN] %s\n' "$*"; warned=$((warned + 1)); }
hint() { printf '       %s\n' "$*"; }

cn() {
  openssl x509 -inform DER -noout -subject -nameopt multiline 2>/dev/null \
    | sed -n 's/^ *commonName *= //p'
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

if [[ -z "$ESP" ]]; then
  ESP=$(bootctl --print-esp-path 2>/dev/null || echo /boot)
fi
ESP=${ESP%/}

check_secure_boot() {
  local sb_out
  sb_out=$(sbctl status 2>/dev/null || true)
  if grep -q 'Secure Boot:.*Enabled' <<< "$sb_out"; then
    ok "Secure Boot is enabled"
  else
    fail "Secure Boot is disabled"
    hint "Run sudo eac-enroll-ca --execute, then enable Secure Boot in UEFI firmware."
  fi

  if grep -q 'Setup Mode:.*Disabled' <<< "$sb_out"; then
    ok "Setup Mode is disabled"
  else
    fail "Firmware is in Setup Mode"
    hint "Enroll keys with sudo eac-enroll-ca --execute."
  fi
}

check_tpm() {
  local tpm_ver
  tpm_ver=$(cat "$SYS_ROOT/class/tpm/tpm0/tpm_version_major" 2>/dev/null || true)
  if [[ "$tpm_ver" == "2" ]]; then
    ok "TPM 2.0 found"
  else
    fail "No TPM 2.0 found"
    hint "Enable AMD fTPM / Intel PTT in UEFI firmware settings."
    return
  fi

  if [[ -d "$SYS_ROOT/class/tpm/tpm0/pcr-sha256" ]]; then
    ok "SHA-256 PCR bank is active"
  else
    fail "SHA-256 PCR bank is not active"
    hint "Enable SHA-256 PCR bank in UEFI firmware settings."
  fi
}

load_ca() {
  if [[ -r "$EAC_CA_DER" ]]; then
    cp -- "$EAC_CA_DER" "$tmp/eac.der"
    have_ca=1
    return
  fi
  if [[ -r "$EAC_CA" ]] && openssl x509 -in "$EAC_CA" -outform DER -out "$tmp/eac.der" 2>/dev/null; then
    have_ca=1
    return
  fi
  fail "$EAC_CA is missing"
  hint "Rebuild with workstation.eac.enable = true."
}

check_db() {
  local der same_name=0
  [[ "$have_ca" -eq 1 ]] || return 0

  if ! sbctl --disable-landlock --quiet export-enrolled-keys --dir "$tmp/keys" >/dev/null 2>&1; then
    sbctl export-enrolled-keys --dir "$tmp/keys" >/dev/null 2>&1 || true
  fi

  shopt -s nullglob
  for der in "$tmp"/keys/DB/*.der; do
    if cmp -s "$der" "$tmp/eac.der"; then
      ok "$EAC_CA_NAME is enrolled in UEFI db"
      return
    elif [[ "$(cn < "$der")" == "$EAC_CA_NAME" ]]; then
      same_name=1
    fi
  done

  if [[ "$same_name" -eq 1 ]]; then
    fail "A certificate named $EAC_CA_NAME is enrolled, but does not match $EAC_CA"
  else
    fail "$EAC_CA_NAME is not enrolled in UEFI db"
    hint "Enroll it with: sudo eac-enroll-ca --execute"
  fi
}

check_signature() {
  local file="$1" sigs
  [[ "$have_ca" -eq 1 ]] || return 0

  if [[ ! -f "$file" ]]; then
    fail "$file is missing"
    return
  fi

  sigs=$(sbverify --list "$file" 2>/dev/null | grep -c '^signature' || true)
  if sbverify --cert "$EAC_CA" "$file" >/dev/null 2>&1; then
    if [[ "$sigs" -eq 1 ]]; then
      ok "$file has a single CachyOS EAC CA signature"
    else
      fail "$file has $sigs signatures (expected 1; remove from sbctl and rebuild)"
    fi
  else
    fail "$file is not signed by $EAC_CA_NAME"
  fi
}

check_boot_files() {
  check_signature "$ESP/EFI/systemd/systemd-bootx64.efi"
  check_signature "$ESP/EFI/BOOT/BOOTX64.EFI"
  check_signature "$ESP/EFI/nixos-eac/vmlinuz"

  if [[ -f "$ESP/loader/entries/nixos-eac.conf" ]]; then
    ok "$ESP/loader/entries/nixos-eac.conf exists"
  else
    fail "$ESP/loader/entries/nixos-eac.conf is missing"
    hint "Rebuild with config-apply --boot-only."
  fi

  local tracked
  tracked=$(sbctl list-files 2>/dev/null | grep -E 'nixos-eac|systemd-bootx64\.efi|BOOTX64\.EFI' || true)
  if [[ -n "$tracked" ]]; then
    fail "sbctl is tracking CachyOS-signed boot files (would overwrite signatures)"
    hint "Remove those paths with: sudo sbctl remove-file <path>, then rebuild."
  else
    ok "sbctl does not track CachyOS-signed boot files"
  fi
}

on_cmdline() {
  [[ "$(tr ' ' '\n' < "$PROC_CMDLINE" | grep "^${1%%=*}=" | tail -n1)" == "$1" ]]
}

check_cmdline() {
  local opt
  local -a opts=(
    "lockdown=integrity"
    "lsm=landlock,lockdown,yama,integrity,bpf"
    "iommu.passthrough=0"
    "module.sig_enforce=1"
    "sysctl.kernel.kexec_load_disabled=1"
  )
  if grep -qm1 '^vendor_id.*GenuineIntel' "$PROC_CPUINFO" 2>/dev/null; then
    opts+=("intel_iommu=on")
  fi

  for opt in "${opts[@]}"; do
    if on_cmdline "$opt"; then
      ok "cmdline: $opt"
    else
      fail "cmdline missing: $opt"
    fi
  done
}

check_kernel() {
  if grep -q '\[integrity\]' "$SYS_ROOT/kernel/security/lockdown" 2>/dev/null; then
    ok "Kernel lockdown is in integrity mode"
  else
    fail "Kernel lockdown is not in integrity mode"
  fi

  if grep -q 'bpf' "$SYS_ROOT/kernel/security/lsm" 2>/dev/null; then
    ok "BPF LSM is active"
  else
    fail "BPF LSM is not active"
  fi

  if [[ "$(cat "$SYS_ROOT/module/module/parameters/sig_enforce" 2>/dev/null || true)" == "Y" ]]; then
    ok "Module signatures are enforced"
  else
    fail "Module signatures are not enforced"
  fi

  if [[ "$(cat "$PROC_ROOT/sys/kernel/kexec_load_disabled" 2>/dev/null || true)" == "1" ]]; then
    ok "kexec is disabled"
  else
    fail "kexec is not disabled"
  fi

  if [[ -r "$SYS_ROOT/kernel/btf/vmlinux" ]]; then
    ok "Kernel BTF is available"
  else
    fail "Kernel BTF is missing ($SYS_ROOT/kernel/btf/vmlinux)"
  fi
}

check_iommu() {
  local group dev gpu devs
  local -a gpus=() others=()

  shopt -s nullglob
  local -a types=("$SYS_ROOT"/kernel/iommu_groups/*/type)
  if [[ "${#types[@]}" -eq 0 ]]; then
    fail "IOMMU is disabled"
    hint "Enable IOMMU (AMD-Vi / VT-d) in UEFI firmware settings."
    return
  fi

  if ! grep -qx -e DMA -e DMA-FQ "${types[@]}" 2>/dev/null; then
    fail "IOMMU is in passthrough mode"
    return
  fi

  for group in "$SYS_ROOT"/kernel/iommu_groups/*; do
    [[ "$(cat "$group/type" 2>/dev/null || true)" == "identity" ]] || continue
    gpu=''
    devs=''
    for dev in "$group"/devices/*; do
      if [[ "$(cat "$dev/vendor" 2>/dev/null || true)" == "0x1002" ]] \
         && [[ "$(cat "$dev/class" 2>/dev/null || true)" == 0x03* ]]; then
        gpu=${dev##*/}
      fi
      devs+=" ${dev##*/}"
    done
    if [[ -n "$gpu" ]]; then
      gpus+=("$gpu")
    else
      others+=("${devs# }")
    fi
  done

  for devs in "${others[@]}"; do
    fail "IOMMU is bypassed by $devs"
    for dev in $devs; do
      if [[ -e "$SYS_ROOT/bus/pci/devices/$dev/driver" ]]; then
        hint "$dev uses driver $(basename "$(readlink -f "$SYS_ROOT/bus/pci/devices/$dev/driver")"); blacklist it in the eac specialisation so eac-iommu-translate can switch it to DMA."
      else
        hint "$dev has no driver; check: systemctl status eac-iommu-translate"
      fi
    done
  done
  if [[ "${#others[@]}" -eq 0 ]]; then
    ok "IOMMU is enabled (DMA translation active)"
  fi
  for gpu in "${gpus[@]}"; do
    warn "IOMMU is bypassed by AMD GPU $gpu (normal kernel default for AMD GPUs)"
  done
}

check_pcr7() {
  local data name verified=0
  local -a others=()
  [[ "$have_ca" -eq 1 ]] || return 0

  local log="$SYS_ROOT/kernel/security/tpm0/binary_bios_measurements"
  if [[ ! -r "$log" ]]; then
    fail "TPM event log ($log) is not readable"
    return
  fi

  tpm2_eventlog "$log" > "$tmp/eventlog" 2>/dev/null || true
  if [[ ! -s "$tmp/eventlog" ]]; then
    fail "TPM event log could not be parsed"
    return
  fi

  while read -r data; do
    [[ "${#data}" -gt 32 ]] || continue
    printf '%s' "${data:32}" | tr 'a-f' 'A-F' | basenc --base16 -d > "$tmp/authority.der" 2>/dev/null || continue
    if cmp -s "$tmp/authority.der" "$tmp/eac.der"; then
      verified=1
      continue
    fi
    name=$(cn < "$tmp/authority.der")
    if [[ -z "$name" ]]; then
      name="an unnamed certificate or hash"
    elif [[ "$name" == "$EAC_CA_NAME" ]]; then
      name="a different certificate named $EAC_CA_NAME"
    fi
    others+=("$name")
  done < <(awk '/EventNum:/ {f=0} /EV_EFI_VARIABLE_AUTHORITY/ {f=1} f && /VariableData:/ {print $2; f=0}' \
             "$tmp/eventlog" | tr -d '"')

  if [[ "$verified" -eq 1 ]]; then
    ok "Measured boot (PCR 7) verified by $EAC_CA_NAME"
  elif [[ "${#others[@]}" -eq 0 ]]; then
    fail "Firmware recorded no Secure Boot authority in PCR 7"
  else
    fail "Measured boot (PCR 7) was NOT verified by $EAC_CA_NAME"
  fi

  for name in "${others[@]}"; do
    [[ "$name" == Microsoft* ]] || warn "Boot was also verified by $name"
  done
}

check_service() {
  if systemctl list-unit-files easyanticheat_eos.socket >/dev/null 2>&1 \
     && systemctl list-unit-files easyanticheat_eos.socket | grep -q 'easyanticheat_eos\.socket'; then
    local state
    state=$(systemctl is-active easyanticheat_eos.socket 2>/dev/null || true)
    ok "easyanticheat_eos.socket installed (state: ${state:-unknown})"
  else
    printf '[INFO] easyanticheat_eos.socket not installed yet (installed on first Fortnite launch or via workstation.eac.serviceBinary)\n'
  fi
}

summary() {
  printf '\n'
  if [[ "$failed" -eq 1 ]]; then
    printf '1 check failed.\n'
  elif [[ "$failed" -gt 1 ]]; then
    printf '%d checks failed.\n' "$failed"
  elif [[ "${1:-}" == "boot-files" ]]; then
    printf 'Boot files are ready. Run sudo eac-boot-once to boot into NixOS (EAC) and verify the running kernel.\n'
  elif [[ "$warned" -gt 0 ]]; then
    printf 'All required checks passed (%d warning(s) above).\n' "$warned"
  else
    printf 'All checks passed. This boot meets Easy Anti-Cheat Linux v2 requirements.\n'
  fi
  exit $((failed > 0))
}

kernel_rel="${EAC_UNAME_R:-$(uname -r)}"

check_secure_boot
check_tpm
load_ca
check_db
check_boot_files

if [[ "$kernel_rel" != *-cachyos-eac ]]; then
  printf '[INFO] Currently running %s (not the EAC kernel).\n' "$kernel_rel"
  summary boot-files
fi

ok "Running CachyOS EAC kernel ($kernel_rel)"
check_cmdline
check_kernel
check_iommu
check_pcr7
check_service
summary
