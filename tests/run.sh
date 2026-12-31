#!/usr/bin/env bash
# All checks, as GitHub runs them. `tests/run.sh homes` also needs root.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

copy() { # a clean copy with stand-ins for the two files that only the laptop has
  git ls-files --cached --others --exclude-standard | while read -r f; do [[ ! -e "$f" ]] || cp --parents "$f" "$1/"; done
  cp tests/hardware-configuration.nix tests/local-system.json "$1/nixos/"
}
mkdir "$work/one" "$work/two"
copy "$work/one"
copy "$work/two"
system='nixosConfigurations.nixos.config.system.build.toplevel.drvPath'

echo '== The whole system evaluates, and twice gives the same result'
one=$(nix eval --raw --no-write-lock-file "path:$work/one#$system")
two=$(nix eval --raw --no-write-lock-file "path:$work/two#$system")
[[ "$one" == "$two" ]]
echo "$one"

echo '== Without the laptop files it stops and says why'
rm "$work/two/nixos/hardware-configuration.nix"
! message=$(nix eval --raw --no-write-lock-file "path:$work/two#$system" 2>&1)
grep -q 'nixos/hardware-configuration.nix is missing' <<<"$message"

echo '== Generated files are valid, and the commands build'
nix build --no-link --no-write-lock-file "path:$work/one#checks.x86_64-linux.configs" \
  "path:$work/one#build" "path:$work/one#up"

if [[ "${1:-}" == homes ]]; then
  echo '== An empty home and an old, messy one end up the same'
  home=$(nix build --no-link --print-out-paths --no-write-lock-file "path:$work/one#checks.x86_64-linux.home")
  zen=$(nix build --no-link --print-out-paths --no-write-lock-file "path:$work/one#nixosConfigurations.nixos.config.system.build.zen-tabs")
  sudo bash tests/homes.sh "$home" "$zen/bin/zen-tabs"
fi
