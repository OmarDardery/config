#!/usr/bin/env bash
set -euo pipefail
repository=OmarDardery/config
repo_dir="${HOME:?HOME must be set}/config"
revision=
host=
hardware=
build_only=false
boot_only=false
update_inputs=false
pin_update=true
repository_selected=false
nixflags=(--extra-experimental-features 'nix-command flakes')
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
  cat <<'HELP'
Usage: nix run github:OmarDardery/config -- [OWNER/REPO] [OPTIONS]
Build and apply NixOS with integrated Home Manager. Requires NixOS.
  --repo-dir DIR  Checkout location (default: ~/config)
  --ref REF       Git branch, tag or commit for a NEW checkout
  --host NAME     NixOS configuration (default: profile.nix hostName)
  --hardware NAME generic or asus-tuf-a14 (default: detect the TUF A14)
  --update        Update flake inputs before building (used by up)
  --no-pin-update Keep the committed CachyOS EAC pins
  --build-only    Build without switching the running system
  --boot-only     Install a boot generation without switching the running system
  -h, --help      Show help
Repository accepts OWNER/REPO, github:OWNER/REPO, or an HTTPS GitHub URL.
Existing checkouts keep your source edits; pull source changes with Git.
up updates the checkout's flake.lock and applies the result.
Generated identity, bootloader, state versions and hardware stay local.
Other distros: the root nix run command automatically applies standalone Home Manager.
HELP
}
while (($#)); do
  case "$1" in
    --repo-dir|--ref|--host|--hardware)
      (($# >= 2)) && [[ -n "$2" && "$2" != -* ]] || die "$1 requires a value"
      case "$1" in
        --repo-dir) repo_dir=$2 ;;
        --ref) revision=$2 ;;
        --host) host=$2 ;;
        --hardware) hardware=$2 ;;
      esac
      shift 2 ;;
    --update) update_inputs=true; shift ;;
    --no-pin-update|--no-eac-update) pin_update=false; shift ;;
    --build-only) build_only=true; shift ;;
    --boot-only) boot_only=true; shift ;;
    --activate) shift ;; # Compatibility with the previous bootstrap command.
    -h|--help) usage; exit 0 ;;
    -*) die "unknown option: $1" ;;
    *)
      [[ "$repository_selected" == false ]] || die 'provide only one repository'
      repository=$1; repository_selected=true; shift ;;
  esac
done
[[ "$build_only" != true || "$boot_only" != true ]] || die '--boot-only and --build-only cannot be combined'
[[ $(id -u) != 0 ]] || die 'run as your normal user, not root or sudo'
[[ -e /etc/NIXOS ]] || die 'use the non-nixos flake on Fedora, Debian and other Linux distros'
[[ $(uname -m) == x86_64 ]] || die 'this workstation currently supports x86_64-linux only'
command -v nix >/dev/null || die 'install Nix first: https://nixos.org/download/'
repository=${repository#github:}
repository=${repository#https://github.com/}
repository=${repository%/}
repository=${repository%.git}
[[ "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die 'expected a GitHub OWNER/REPO or HTTPS repository URL; use --ref for a branch'
[[ -z "$host" || "$host" =~ ^[A-Za-z0-9_-]+$ ]] || die 'invalid host name'
[[ -z "$hardware" || "$hardware" == generic || "$hardware" == asus-tuf-a14 ]] || die 'unknown hardware profile'
username=$(id -un)
# Zen rewrites its spaces and pins while it runs, so a rebuild leaves them alone.
# It holds a lock on this file for as long as it is open.
zen_lock="${XDG_CONFIG_HOME:-$HOME/.config}/zen/default/.parentlock"
if [[ -e "$zen_lock" ]] && grep -q ":$(stat -c %i "$zen_lock") " /proc/locks 2>/dev/null; then
  printf 'Warning: Zen is open. Changes to its spaces or pins will be skipped; close it and run build again to apply them.\n' >&2
fi
[[ "$username" =~ ^[A-Za-z_][A-Za-z0-9_-]*$ ]] || die 'unsupported account name'
repo_dir=$(realpath -m -- "$repo_dir")
[[ "$repo_dir" != *[\?#]* ]] || die 'checkout path cannot contain ? or #'
lock_dir="${XDG_STATE_HOME:-$HOME/.local/state}/nix-config"
mkdir -p -- "$lock_dir"
exec 9>"$lock_dir/apply.lock"
flock -n 9 || die 'another configuration apply is running'
if [[ -e "$repo_dir" || -L "$repo_dir" ]]; then
  [[ -d "$repo_dir/.git" || -f "$repo_dir/.git" ]] || die "$repo_dir exists but is not a Git checkout"
  origin=$(git -C "$repo_dir" remote get-url origin)
  origin=${origin#https://github.com/}; origin=${origin#git@github.com:}; origin=${origin%.git}
  if [[ "$repository_selected" == false ]]; then repository=$origin; fi
  [[ "$origin" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die 'checkout origin must be a GitHub repository'
  [[ "$origin" == "$repository" ]] || die "checkout origin differs from $repository; select its repository or another --repo-dir"
  [[ -z "$revision" ]] || die '--ref only applies to a new checkout; switch the existing checkout with Git first'
else
  mkdir -p -- "$(dirname -- "$repo_dir")"
  if [[ -z "$revision" ]]; then
    git clone --depth 1 -- "https://github.com/$repository.git" "$repo_dir"
  else
    git clone -- "https://github.com/$repository.git" "$repo_dir"
    git -C "$repo_dir" checkout "$revision"
  fi
fi
[[ -f "$repo_dir/flake.nix" && -f "$repo_dir/flake.lock" && -f "$repo_dir/nixos/profile.nix" ]] || die 'checkout needs the root flake and nixos/profile.nix; update the checkout with Git first'
flake="path:$repo_dir"
bash "$repo_dir/scripts/copy-hardware.sh" "$repo_dir" --if-missing
# Capture the installed system once. Later updates retain these stateful defaults.
if [[ ! -s "$repo_dir/nixos/local-system.json" ]]; then
  temporary=$(mktemp "$repo_dir/nixos/.local-system.XXXXXXXX")
  trap 'rm -f -- "$temporary"' EXIT
  CONFIG_FLAKE="$flake" CONFIG_USER="$username" CONFIG_HOST="$(uname -n)" \
    nix "${nixflags[@]}" eval --impure --json --no-write-lock-file --expr '
      let f = builtins.getFlake (builtins.getEnv "CONFIG_FLAKE");
      in import (f.outPath + "/scripts/installed-system.nix") {
        nixpkgs = f.inputs.nixpkgs;
        username = builtins.getEnv "CONFIG_USER";
        hostName = builtins.getEnv "CONFIG_HOST";
      }' > "$temporary"
  jq -e '.stateVersion and .bootLoader' "$temporary" >/dev/null || die 'could not read installed bootloader/state version'
  chmod 600 "$temporary"
  mv -fT -- "$temporary" "$repo_dir/nixos/local-system.json"
fi
if [[ -z "$hardware" ]]; then
  if [[ -f "$repo_dir/nixos/local-profile.nix" ]] && [[ $(<"$repo_dir/nixos/local-profile.nix") == *hardwareProfile* ]]; then
    hardware=$(nix "${nixflags[@]}" eval --raw --no-write-lock-file "$flake#lib.deployment.hardwareProfile")
  elif [[ -r /sys/class/dmi/id/product_name ]] && [[ $(</sys/class/dmi/id/product_name) == *FA401* ]]; then
    hardware=asus-tuf-a14
  else
    hardware=generic
  fi
fi
if [[ -z "$host" && -f "$repo_dir/nixos/local-profile.nix" ]]; then
  host=$(nix "${nixflags[@]}" eval --raw --no-write-lock-file "$flake#lib.deployment.hostName")
fi
# JSON strings become Nix strings after escaping Nix interpolation.
nix_string() { jq -nr --arg value "$1" '$value | tojson | gsub("\\$\\{"; "\\${")'; }
temporary=$(mktemp "$repo_dir/nixos/.local-profile.XXXXXXXX")
trap 'rm -f -- "$temporary"' EXIT
{
  printf '# Generated by config-apply; personal defaults remain in profile.nix.\n{\n'
  printf '  username = %s;\n' "$(nix_string "$username")"
  printf '  homeDirectory = %s;\n' "$(nix_string "$HOME")"
  printf '  configRepo = %s;\n' "$(nix_string "$repo_dir")"
  # Add the personal data disk only on a machine that actually has it.
  if [[ -e /dev/disk/by-uuid/71d4d606-a6ef-42bb-b63c-8f5a8fee4b24 ]]; then
    printf '  storageUUID = "71d4d606-a6ef-42bb-b63c-8f5a8fee4b24";\n'
  fi
  printf '  system = "x86_64-linux";\n'
  printf '  hardwareProfile = %s;\n' "$(nix_string "$hardware")"
  [[ -z "$host" ]] || printf '  hostName = %s;\n' "$(nix_string "$host")"
  printf '}\n'
} > "$temporary"
chmod 600 "$temporary"
mv -fT -- "$temporary" "$repo_dir/nixos/local-profile.nix"
if [[ "$update_inputs" == true ]]; then nix "${nixflags[@]}" flake update --flake "$flake"; fi
[[ -n "$host" ]] || host=$(nix "${nixflags[@]}" eval --no-write-lock-file --raw "$flake#lib.deployment.hostName")
[[ "$host" =~ ^[A-Za-z0-9_-]+$ ]] || die 'invalid configured host name'
# CachyOS publishes only its latest signed EAC kernel; follow it instead of a
# hand-pinned version. Offline: keep the committed pins.
if [[ "$pin_update" == true ]] \
  && [[ $(nix "${nixflags[@]}" eval --no-write-lock-file "$flake#nixosConfigurations.$host.config.workstation.eac.enable") == true ]]; then
  (cd -- "$repo_dir" && nix "${nixflags[@]}" run --no-write-lock-file "$flake#eac-update") \
    || printf 'Warning: could not refresh CachyOS EAC pins; using the committed ones.\n' >&2
fi
# A broken binary cache (HTTP 5xx) makes Nix retry every lookup with long
# backoffs. Probe the configured caches once and skip unhealthy ones this run;
# paths they would have supplied are built locally instead.
cache_flags=()
healthy=()
dropped=false
read -ra caches <<<"$(nix "${nixflags[@]}" config show substituters 2>/dev/null || true)"
for cache in "${caches[@]}"; do
  # A missing narinfo answers 404 on a healthy cache.
  status=$(curl -sS -o /dev/null -w '%{http_code}' --connect-timeout 5 --max-time 8 \
    "${cache%/}/00000000000000000000000000000000.narinfo" 2>/dev/null || true)
  if [[ "$status" == 200 || "$status" == 404 ]]; then
    healthy+=("$cache")
  else
    printf 'Warning: skipping binary cache %s (HTTP %s); its paths will build locally.\n' "$cache" "${status:-000}" >&2
    dropped=true
  fi
done
# If nothing answers (offline), keep the configured list untouched.
if [[ "$dropped" == true && ${#healthy[@]} -gt 0 ]]; then
  cache_flags=(--option substituters "${healthy[*]}")
fi
target="$flake#nixosConfigurations.$host.config.system.build.toplevel"
printf 'Building NixOS system %s for %s...\n' "$host" "$username"
if [[ "$build_only" == true ]]; then
  nix "${nixflags[@]}" build "${cache_flags[@]}" --no-write-lock-file --no-link "$target"
  printf 'Build succeeded. Nothing activated.\n'
else
  command -v sudo >/dev/null || die 'sudo is required to activate NixOS'
  rebuild_flags=(--flake "$flake#$host" --option experimental-features 'nix-command flakes' "${cache_flags[@]}" --no-write-lock-file)
  before=$(readlink -f /run/current-system || true)
  # nixos-rebuild builds before switching; no separate pre-build is needed.
  if [[ "$boot_only" == true ]]; then
    sudo nixos-rebuild boot "${rebuild_flags[@]}"
    printf '%s\n' 'Boot generation installed; reboot when ready. Current session remains untouched.'
  elif [[ "$(uname -r)" == *-cachyos-eac* ]]; then
    # Booted into NixOS (EAC): stay on its kernel, modules and lockdown settings.
    sudo nixos-rebuild switch "${rebuild_flags[@]}" --specialisation eac
  else
    sudo nixos-rebuild switch "${rebuild_flags[@]}"
  fi
  # Show which packages changed (the new boot default when --boot-only).
  after=$(readlink -f /nix/var/nix/profiles/system || true)
  if [[ -n "$before" && -n "$after" && "$before" != "$after" ]] && command -v nvd >/dev/null; then
    nvd diff "$before" "$after" || true
  fi
fi
printf 'Checkout: %s\n' "$repo_dir"
