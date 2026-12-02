# Enroll the CachyOS EAC CA certificate (and local sbctl keys for normal NixOS
# kernels) into UEFI Secure Boot db, then sign existing normal NixOS kernels.
#
# Dry-run by default; pass --execute to touch UEFI variables or sign files.
set -euo pipefail

EAC_CA="${EAC_CA:-/etc/cachyos-eac/cachyos-eac-ca.crt}"
EAC_CA_DER="${EAC_CA_DER:-/etc/cachyos-eac/cachyos-eac-ca.der}"
SBCTL_CUSTOM_DB="${EAC_SBCTL_CUSTOM_DB:-/var/lib/sbctl/keys/custom/db/cachyos-eac-ca.der}"
SBCTL_DB_KEY="${EAC_SBCTL_DB_KEY:-/var/lib/sbctl/keys/db/db.key}"
SBCTL_DB_CERT="${EAC_SBCTL_DB_CERT:-/var/lib/sbctl/keys/db/db.pem}"
ESP="${EAC_ESP:-}"
EXECUTE=0

usage() {
  cat <<'EOF'
Usage: eac-enroll-ca [--execute]

Dry-run by default (prints planned actions without modifying UEFI variables).
Pass --execute to:
  1. Stage the CachyOS EAC CA certificate for sbctl.
  2. In UEFI Setup Mode: create local sbctl keys (if absent) and enroll
     local keys + Microsoft keys + CachyOS EAC CA (omits --firmware-builtin
     to avoid duplicate-key Secure Boot violations on ASUS/Gigabyte boards).
  3. If Secure Boot is already enabled with sbctl keys: append only the
     CachyOS EAC CA to UEFI db without requiring Setup Mode.
  4. Sign existing normal NixOS kernels (/boot/EFI/nixos/*-bzImage.efi) with
     the local db key while strictly skipping all CachyOS-signed binaries.
EOF
}

while (($#)); do
  case "$1" in
    --execute) EXECUTE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Error: unknown option: %s\n' "$1" >&2; exit 1 ;;
  esac
done

if [[ "${EAC_ALLOW_NONROOT:-0}" != "1" && "$(id -u)" -ne 0 ]]; then
  printf 'Error: run as root: sudo eac-enroll-ca [--execute]\n' >&2
  exit 1
fi

for f in "$EAC_CA" "$EAC_CA_DER"; do
  if [[ ! -r "$f" ]]; then
    printf 'Error: missing %s (rebuild with workstation.eac.enable = true first)\n' "$f" >&2
    exit 1
  fi
done

if [[ -z "$ESP" ]]; then
  ESP=$(bootctl --print-esp-path 2>/dev/null || echo /boot)
fi
ESP=${ESP%/}

run() {
  if [[ "$EXECUTE" -eq 1 ]]; then
    "$@"
  else
    printf '+ %s\n' "$*"
  fi
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ca_is_enrolled() {
  local der
  rm -rf -- "$tmp/keys"
  if ! sbctl --disable-landlock --quiet export-enrolled-keys --dir "$tmp/keys" >/dev/null 2>&1; then
    sbctl export-enrolled-keys --dir "$tmp/keys" >/dev/null 2>&1 || return 1
  fi
  shopt -s nullglob
  for der in "$tmp"/keys/DB/*.der; do
    if cmp -s "$der" "$EAC_CA_DER"; then
      return 0
    fi
  done
  return 1
}

sb_out=$(sbctl status 2>/dev/null || true)
setup_mode=0
secure_boot=0
grep -q 'Setup Mode:.*Enabled' <<< "$sb_out" && setup_mode=1
grep -q 'Secure Boot:.*Enabled' <<< "$sb_out" && secure_boot=1

if [[ "$EXECUTE" -eq 0 ]]; then
  printf 'Dry-run mode (pass --execute to apply changes).\n\n'
fi

run install -Dm644 "$EAC_CA_DER" "$SBCTL_CUSTOM_DB"

if ca_is_enrolled; then
  printf 'CachyOS EAC CA is already enrolled in UEFI db; skipping key enrollment.\n'
elif [[ "$setup_mode" -eq 1 ]]; then
  if [[ ! -f "$SBCTL_DB_KEY" ]]; then
    run sbctl create-keys
  fi
  # Omit --firmware-builtin: ASUS and Gigabyte boards can fail with duplicate
  # keys and raise a Secure Boot Violation when it is passed.
  run sbctl enroll-keys --microsoft --custom
elif [[ "$secure_boot" -eq 1 && -f "$SBCTL_DB_KEY" ]]; then
  run sbctl enroll-keys --append --partial db --custom --ignore-immutable
else
  printf 'Error: firmware is not in Setup Mode and no existing sbctl Secure Boot setup was found.\n' >&2
  printf 'Enter UEFI setup (systemctl reboot --firmware-setup), disable Secure Boot,\n' >&2
  printf 'delete/clear Secure Boot keys to enter Setup Mode, reboot, then re-run.\n' >&2
  exit 1
fi

sign_normal_kernels() {
  if [[ "$EXECUTE" -eq 1 && ( ! -f "$SBCTL_DB_KEY" || ! -f "$SBCTL_DB_CERT" ) ]]; then
    printf 'Warning: %s not found; skipping normal kernel signing.\n' "$SBCTL_DB_KEY" >&2
    return
  fi

  shopt -s nullglob
  local img
  for img in "$ESP"/EFI/nixos/*-bzImage.efi; do
    if sbverify --cert "$EAC_CA" "$img" >/dev/null 2>&1; then
      printf 'Skipping CachyOS-signed kernel: %s\n' "$img"
      continue
    fi
    if [[ -f "$SBCTL_DB_CERT" ]] && sbverify --cert "$SBCTL_DB_CERT" "$img" >/dev/null 2>&1; then
      printf 'Already signed with local key: %s\n' "$img"
      continue
    fi
    run sbsign --key "$SBCTL_DB_KEY" --cert "$SBCTL_DB_CERT" --output "$img" "$img"
  done
}

sign_normal_kernels

printf '\n'
if [[ "$EXECUTE" -eq 0 ]]; then
  printf 'Dry-run complete. Re-run with: sudo eac-enroll-ca --execute\n'
elif [[ "$secure_boot" -eq 0 ]]; then
  printf 'Enrollment complete. Next steps:\n'
  printf '  1. Reboot into UEFI firmware (systemctl reboot --firmware-setup) and enable Secure Boot.\n'
  printf '  2. Boot normally to confirm Secure Boot works.\n'
  printf '  3. Run sudo eac-boot-once to boot NixOS (EAC), then sudo eac-status.\n'
else
  printf 'Enrollment complete. Run sudo eac-boot-once to boot NixOS (EAC), then sudo eac-status.\n'
fi
