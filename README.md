# Desktop configuration

One entry point for NixOS and other Linux distributions:

```sh
nix --extra-experimental-features 'nix-command flakes' run github:OmarDardery/config
```

Run as your normal user. The installer clones into `~/config` and records local
identity without committing machine-specific files.

| System | Scope |
| --- | --- |
| NixOS, x86_64 | Desktop, apps, hardware/services and integrated Home Manager |
| Other Linux, x86_64/aarch64 | Standalone Home Manager dotfiles, cursor and explicitly selected user Flatpaks |

NixOS captures the installed hardware, bootloader and state versions before its
first rebuild. Other distros keep their existing desktop session and drivers;
native Flatpak and desktop prerequisites must be installed through the distro.
NixOS installs desktop applications; standalone Home Manager preserves the distro's
packages, login shell and GPU drivers while managing shared configuration.
Configured files are backed up before Home Manager takes ownership.

## Daily use

| Command | Action |
| --- | --- |
| `build` / `config-apply` | Apply the local checkout with the locked versions |
| `up` | Update the active flake's lockfile, then apply |
| `config-apply --build-only` | Build without activating or installing host prerequisites |
| `config-apply --boot-only` (NixOS) | Install next boot generation without activating it yet |
| `config-doctor` (NixOS) | Report kernel, NVIDIA, boot time and device state |

`up` preserves source edits and does not pull Git commits. To receive repository
changes, run `git -C ~/config pull --ff-only`, then `up`. Review and commit changed
lockfiles. Restart Zsh after the first activation to pick up aliases.

From a checkout, `bash setup.sh` uses the same installer. Use `--repo-dir DIR` for
another location, or `OWNER/REPO` for a fork. `--ref BRANCH` applies only to a new
clone; select that branch in the initial `nix run` URL too. Existing checkouts are
never reset or switched automatically.

## Where settings belong

| Location | Responsibility |
| --- | --- |
| `flake.nix` | NixOS output and operating-system routing |
| `nixos/configuration.nix` | Machine composition and feature defaults |
| `nixos/system/` | System features and services |
| `nixos/home/` | NixOS user configuration and desktop integration |
| `non-nixos/home/` | Standalone desktop modules |
| `non-nixos/packages.nix` | Shared desktop app and font selections |
| `non-nixos/dotfiles/` | Shared static app settings |
| `templates/project/` | `shell.nix` to start a project from |
| `scripts/`, `non-nixos/*.sh` | Installers and native host integration |
| `tests/` | Isolated regression and CI checks |

Edit sources here and reapply. Settings changed inside VSCodium and
`.zshrc.local` remain available. Development tools belong in each project's own
`shell.nix`; `templates/project` is a starting point (see
[nixos/README.md](nixos/README.md#projects)).

## NixOS defaults and recovery

NixOS x86_64 hosts use CachyOS's latest release kernel via its pinned flake overlay. The ASUS TUF
A14 profile adds NVIDIA/PRIME, peripherals and an 80% battery cap. Noctalia Greeter supplies the
greetd login screen; Umbriel starts Noctalia. Generic hosts use their generated
hardware configuration.

Gaming, engineering, diagnostics and Tailscale default to on.
Printing/scanning are available but disabled by default; set
`workstation.printing.enable = true;` to enable them.
Set `workstation.<feature>.enable = false;` in `nixos/configuration.nix` to opt out.
The personal data mount and backups are enabled only when the disk is detected.

Ignored hardware, identity and state-version files must be included with `path:`:

```sh
sudo nixos-rebuild switch --flake "path:$HOME/config#nixos"
sudo nixos-rebuild switch --rollback
```

State versions stay fixed across updates. NixOS uses `.bak` conflict backups;
standalone Home Manager uses unique backup suffixes. Flatpak data and versions
are outside Nix generation rollback.

## Checks

With Nix and flake support available, run the same checks as CI:

```sh
bash tests/check-native.sh x86_64-linux
bash tests/check-native.sh aarch64-linux
bash tests/check-nixos.sh
```

These use temporary profiles/hardware and never activate a home or system. Native
`nix flake check --no-build` also evaluates home generations for both architectures.

[NixOS guide](nixos/README.md) · [Standalone guide](non-nixos/README.md) ·
[EAC Linux v2](nixos/EAC.md) · [Manual Nix apps](nixos/APPS.md) · [Shortcuts](nixos/SHORTCUTS.md) ·
[Updates](nixos/UPDATES.md) · [Theming](nixos/THEMING.md) · [Backups](nixos/BACKUPS.md)
