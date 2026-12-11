# Reboot once into NixOS (EAC) or the normal NixOS generation; later reboots
# return to the configured default entry.
set -euo pipefail

EAC_CA="${EAC_CA:-/etc/cachyos-eac/cachyos-eac-ca.crt}"
ESP="${EAC_ESP:-}"
EAC_ENTRY="${EAC_ENTRY:-nixos-eac.conf}"
DRY_RUN=0
TARGET=

usage() {
  cat <<'HELP'
Usage: boot-once eac|normal [--dry-run]

  eac     Verify the CachyOS-signed loader and kernel, then reboot into NixOS (EAC).
  normal  Reboot into the latest normal NixOS generation (CachyOS kernel with
          xpadneo and all modules).
HELP
}

while (($#)); do
  case "$1" in
    eac|normal) TARGET=$1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Error: unknown option: %s\n' "$1" >&2; usage >&2; exit 1 ;;
  esac
done
[[ -n "$TARGET" ]] || { usage >&2; exit 1; }

if [[ "${EAC_ALLOW_NONROOT:-0}" != "1" && "$(id -u)" -ne 0 ]]; then
  printf 'Error: run as root: sudo boot-once %s\n' "$TARGET" >&2
  exit 1
fi

if [[ -z "$ESP" ]]; then
  ESP=$(bootctl --print-esp-path 2>/dev/null || echo /boot)
fi
ESP=${ESP%/}

if [[ "$TARGET" == normal ]]; then
  # Recorded by the EAC install hook before it makes NixOS (EAC) the default.
  record="$ESP/EFI/nixos-eac/normal-entry"
  [[ -s "$record" ]] || { printf 'Error: missing %s (rebuild with config-apply first)\n' "$record" >&2; exit 1; }
  entry=$(<"$record")
else
  for required in \
    "$EAC_CA" \
    "$ESP/loader/entries/$EAC_ENTRY" \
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
  entry=$EAC_ENTRY
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
  printf '+ systemctl reboot --boot-loader-entry=%s\n' "$entry"
  exit 0
fi

exec systemctl reboot "--boot-loader-entry=$entry"
