# Reboot once into the CachyOS-signed NixOS (EAC) systemd-boot entry.
# Subsequent reboots return to the normal NixOS default entry.
set -euo pipefail

EAC_CA="${EAC_CA:-/etc/cachyos-eac/cachyos-eac-ca.crt}"
ESP="${EAC_ESP:-}"
ENTRY="${EAC_ENTRY:-nixos-eac.conf}"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: eac-boot-once [--dry-run]

Verifies the CachyOS-signed systemd-boot loader and EAC kernel on the EFI
system partition, then sets the next boot entry to NixOS (EAC) and reboots.
The reboot after your gaming session returns to your normal NixOS generation.
EOF
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Error: unknown option: %s\n' "$1" >&2; exit 1 ;;
  esac
done

if [[ "${EAC_ALLOW_NONROOT:-0}" != "1" && "$(id -u)" -ne 0 ]]; then
  printf 'Error: run as root: sudo eac-boot-once\n' >&2
  exit 1
fi

if [[ -z "$ESP" ]]; then
  ESP=$(bootctl --print-esp-path 2>/dev/null || echo /boot)
fi
ESP=${ESP%/}

for required in \
  "$EAC_CA" \
  "$ESP/loader/entries/$ENTRY" \
  "$ESP/EFI/systemd/systemd-bootx64.efi" \
  "$ESP/EFI/nixos-eac/vmlinuz" \
  "$ESP/EFI/nixos-eac/initrd"
do
  if [[ ! -f "$required" ]]; then
    printf 'Error: missing %s (rebuild with config-apply --boot-only first)\n' "$required" >&2
    exit 1
  fi
done

verify_single_cachyos_sig() {
  local file="$1" sigs
  if ! sbverify --cert "$EAC_CA" "$file" >/dev/null 2>&1; then
    printf 'Error: %s is NOT signed by the CachyOS EAC CA; refusing to reboot\n' "$file" >&2
    exit 1
  fi
  sigs=$(sbverify --list "$file" 2>/dev/null | grep -c '^signature' || true)
  if [[ "$sigs" -ne 1 ]]; then
    printf 'Error: %s has %s signatures (expected 1); remove from sbctl and rebuild\n' "$file" "$sigs" >&2
    exit 1
  fi
}

verify_single_cachyos_sig "$ESP/EFI/systemd/systemd-bootx64.efi"
verify_single_cachyos_sig "$ESP/EFI/nixos-eac/vmlinuz"

if [[ "$DRY_RUN" -eq 1 ]]; then
  printf 'Verified %s and %s.\n' "$ESP/EFI/systemd/systemd-bootx64.efi" "$ESP/EFI/nixos-eac/vmlinuz"
  printf '+ systemctl reboot --boot-loader-entry=%s\n' "$ENTRY"
  exit 0
fi

exec systemctl reboot "--boot-loader-entry=$ENTRY"
