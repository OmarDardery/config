#!/usr/bin/env bash
# Reproduce CI with temporary evaluation-only hardware.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp -R nixos non-nixos scripts flakes flake.nix flake.lock "$work/"
rm -f "$work/nixos/hardware-configuration.nix" "$work/nixos/local-profile.nix" "$work/nixos/local-system.json" "$work/non-nixos/local-profile.json"
cp .github/ci-hardware.nix "$work/nixos/hardware-configuration.nix"
flake="path:$work"
nix build "$flake" --no-link --no-write-lock-file
bash -n nixos/scripts/screenshot.sh nixos/scripts/power-policy.sh nixos/scripts/eac-status.sh nixos/scripts/eac-boot-once.sh nixos/scripts/eac-enroll-ca.sh scripts/apply.sh scripts/copy-hardware.sh scripts/doctor.sh
nix run "$flake" -- --help
nix run "$flake#nixos-apply" -- --help
nix flake check "$flake" --all-systems --no-build --no-write-lock-file
# Parse the shared shell helpers and native dotfile with the configured Zsh.
zsh_package=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.nixos.config.home-manager.users.oad.programs.zsh.package^out")
"$zsh_package/bin/zsh" -n non-nixos/dotfiles/zsh/common.zsh
"$zsh_package/bin/zsh" -n non-nixos/dotfiles/zsh/.zshrc
nix eval --impure --json --expr "import ./tests/lean.nix { flake = builtins.getFlake \"$flake\"; }"
nix eval --impure --json --expr "import ./tests/features.nix { flake = builtins.getFlake \"$flake\"; }"
printf '%s\n' '{ hardwareProfile = "asus-tuf-a14"; }' > "$work/nixos/local-profile.nix"
nix eval --impure --json --expr "import ./tests/lean.nix { flake = builtins.getFlake \"$flake\"; }"
# Evaluate the NVIDIA module against both the normal and EAC CachyOS kernels before any host activation.
nix eval --raw --no-write-lock-file "$flake#nixosConfigurations.nixos.config.hardware.nvidia.package.drvPath" >/dev/null
nix eval --raw --no-write-lock-file "$flake#nixosConfigurations.nixos.config.specialisation.eac.configuration.system.build.toplevel.drvPath" >/dev/null
cat > "$work/nixos/local-profile.nix" <<EOF
{ username = "ciuser"; homeDirectory = "/srv/ciuser"; configRepo = "$work"; }
EOF
nix eval --raw "$flake#nixosConfigurations.nixos.config.home-manager.users.ciuser.home.homeDirectory" --no-write-lock-file
rm "$work/nixos/local-profile.nix"
host=$(nix eval --raw "$flake#lib.deployment.hostName" --no-write-lock-file)
profile_user=$(nix eval --raw "$flake#lib.deployment.username" --no-write-lock-file)
compositor=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.programs.umbriel.package")
settings=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.home-manager.users.$profile_user.xdg.configFile.\"umbriel/config.toml\".source")
"$compositor/bin/umbriel" config validate -c "$settings"
"$compositor/bin/umbriel" config validate -c non-nixos/dotfiles/umbriel/config.toml
greeter_package=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.services.displayManager.noctalia-greeter.package")
test -x "$greeter_package/bin/noctalia-greeter-session"
greeter_settings=$(nix build --no-link --print-out-paths --no-write-lock-file --impure --expr "(builtins.getFlake \"$flake\").nixosConfigurations.$host.config.systemd.tmpfiles.settings.\"10-noctalia-greeter\".\"/var/lib/noctalia-greeter/greeter.toml\".\"L+\".argument")
grep -E '^default[[:space:]]*=[[:space:]]*"umbriel"$' "$greeter_settings"
system=$(nix eval --raw "$flake#lib.deployment.system" --no-write-lock-file)
shell_package=$(nix build --no-link --print-out-paths --impure --expr "(builtins.getFlake \"$flake\").inputs.noctalia.packages.$system.default")
shell_settings=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.home-manager.users.$profile_user.xdg.configFile.\"noctalia/config.toml\".source")
"$shell_package/bin/noctalia" config validate "$shell_settings"
"$shell_package/bin/noctalia" config validate non-nixos/dotfiles/noctalia/config.toml
luciole_package=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.programs.luciole.package")
luciole_settings=$(nix build --no-link --print-out-paths --no-write-lock-file "$flake#nixosConfigurations.$host.config.home-manager.users.$profile_user.xdg.configFile.\"luciole/config.toml\".source")
"$luciole_package/bin/luciole" config validate "$luciole_settings"
