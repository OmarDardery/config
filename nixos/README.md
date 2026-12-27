# NixOS configuration

The root flake imports `configuration.nix` and integrates Home Manager as a
NixOS module. `hardware.nix` is selected automatically only for the ASUS TUF A14 (FA401).
Generated hardware, account settings, state versions and boot target stay local
and ignored by Git. Other hosts use generic hardware. x86_64 NixOS hosts use the CachyOS release
kernel via the upstream pinned overlay.

## Structure

| Location | Responsibility |
| --- | --- |
| `configuration.nix` | Compose the desktop, Home Manager and feature defaults |
| `profile.nix` | Account and deployment values, with local overrides |
| `hardware.nix` | ASUS GPU, peripherals and battery policy |
| `system/default.nix` | Imports every `.nix` module in `system/` |
| `system/<feature>.nix` | A feature's option, packages, services and permissions |
| `system/apps.nix` | Everyday apps, CLI utilities, fonts, display tools and Flatpaks |
| `system/desktop.nix` | Umbriel session, Noctalia Greeter, portals and audio |
| `system/networking.nix` | NetworkManager, DNS and Tailscale |
| `system/engineering.nix` | FreeCAD, OrcaSlicer and ESP32 USB access |
| `system/tools.nix` | Diagnostics and Wireshark |
| `home/` | User programs and preferences |
| `../non-nixos/` | Independent native Linux dotfile installer |

Change `workstation.<feature>.enable` in `configuration.nix` to choose bundles.
Each feature declares its own option beside its implementation and defaults to
off when imported alone. The desktop entry point enables your usual bundles.
Diagnostics owns both its tools and MTR; Tailscale owns its VPN and firewall rules.
A new file in `system/` is imported automatically. Keep closely related settings
in one file and split only when a feature has a separate purpose.

## Apply and update

From any directory, after initial setup:

```sh
sudo nixos-rebuild switch --flake "path:$HOME/config#nixos"
```

Use the root flake, not `~/config/nixos`. The explicit `path:` includes ignored
`nixos/hardware-configuration.nix` and `nixos/local-profile.nix`. A Git-style
`--flake .` excludes them. Do not stage generated hardware to work around this.

The initial `nix run github:OmarDardery/config` clones once, prepares those
local files and calls ordinary `nixos-rebuild`. An existing checkout is kept;
source updates use `git -C ~/config pull --ff-only`. `nixos-rebuild` builds before
switching, so there is no second pre-build or custom activation service.

Fish-like Zsh behavior is provided by Home Manager: ghost-text suggestions from
history and command/path completions (Right Arrow or Ctrl+Space to accept),
fuzzy Tab selection, Ctrl+R history search, Ctrl+T file search, Alt+C
directory search, prefix-based Up/Down history, and `!!`/`!$` expansion
on Space. Non-interactive commands running 10 seconds or longer trigger a
desktop notification when `notify-send` and a graphical session are available.
Starship now shows Nix shell and Git context in a compact prompt, with user/host on SSH.
The shared shell helpers add `failed` and `ufailed` status commands,
group completions, and omit commands prefixed with a space from history.

After a successful rebuild, reload the open shell with `exec zsh`. Existing
shells retain aliases from the previous generation. The aliases use checkout-bound commands:

| Command | Action |
| --- | --- |
| `build`, `config-apply` | Apply local settings with the locked versions (never touches `flake.lock`) |
| `up` | Update flake inputs (`flake.lock`), then apply |
| `config-apply --boot-only` | Install a boot generation safely without switching the current session |
| `config-doctor` | Report read-only post-boot hardware and service status |
| `cnf`, `cconf` | Edit or enter the checkout |

`systemd-run` in rebuild output is part of upstream NixOS activation. It is
expected: NixOS uses systemd to manage services and switch configurations. A
reported failed unit is the thing to diagnose; removing systemd would break the OS.

## Desktop and apps

Noctalia Greeter now provides graphical login via greetd, using the pinned
upstream greeter flake (newer than the module Nixpkgs 26.11 ships).
The greeter defaults to Umbriel, uses the macOS cursor and unlocks GNOME Keyring
through greetd PAM. Noctalia can synchronize colors/wallpaper to the greeter;
only the dedicated appearance-sync helper is authorized without a password.
Xorg and XWayland stay disabled; applications requiring X11 compatibility
(including some games) need XWayland enabled.

Reboot after applying the display-manager change; do not restart
`display-manager.service` from inside the desktop session. If the greeter fails,
switch to a TTY and choose the prior NixOS generation from the boot menu.

Umbriel starts Noctalia directly. Windows float and snap by default (stacking),
with Super+D switching the workspace to a niri-like scrolling strip. Focus changes on
click, not on hover. Stacking supports
edge/corner resizing and modifier-dragging. KDE Connect runs without Plasma, with discovery and transfer firewall
ports opened by its NixOS module. Noctalia handles its own runtime state,
and renders the palette in `home/palette.nix` into every app. There is no `desktop-config`
service, palette seeder, state reconciler or font-cache refresh service.
Noctalia takes every screenshot, saves it under Pictures/Screenshots and copies
it to the clipboard; annotation and the color picker are built in too. A top menu bar with Noctalia's
native taskbar widget replaces both the dock and the Smart Taskbar plugin; see
[THEMING.md](THEMING.md).

Zen is the default browser; its spaces and pins are in `home/zen.nix`.

Home Manager directly owns editor settings, shell files and desktop dotfiles.
Edit Nix-managed preferences in `home/` and rebuild. Existing conflicting files
are backed up using Home Manager's `.bak` policy; if a `.bak` already exists,
move it aside before retrying. VSCodium extensions you install yourself and
settings you change in its UI remain yours; the declared ones are merged in at
each rebuild. Claude Code and Google Antigravity are pinned in
`pkgs/vscode-extensions.nix`, so updates do not download them again.

Steam and GameMode use the normal NixOS modules. There is no Millennium/client
fork or theme installer. FreeCAD comes from Nix. ESP32 boards work over USB
through PlatformIO's udev rules; PlatformIO itself belongs in a project's
`shell.nix`.
Heroic (Nixpkgs) installs Epic, GOG and Amazon games.
OrcaSlicer, Discord and ProtonPlus use the declared Flathub installation. Existing Flatpak
apps/data are preserved and configured apps update during activation. The font
mount remains for sandbox compatibility.

The kernel scheduler, zram swap and power-profiles-daemon handle normal power
management; on the ASUS TUF A14, `power-policy` (`system/power.nix`) switches
power profiles and panel refresh rates on AC plug/unplug and GameMode events
(see [PERFORMANCE.md](PERFORMANCE.md)). Manual selections in Noctalia persist
until the next power-source or game transition.
CachyOS latest is selected in `system/performance.nix`; the ASUS NVIDIA
driver follows `pkgs/cachyos-eac.json`, which `config-apply` refreshes from
CachyOS so it always matches the prebuilt signed
`linux-cachyos-eac-nvidia-open` module. An `eac` specialisation
(`system/eac.nix`, see [EAC.md](EAC.md)) provides a CachyOS-signed
`linux-cachyos-eac` boot entry for Easy Anti-Cheat Linux v2 (Fortnite). It is
the default boot entry; normal `linux-cachyos-latest` generations stay in the
menu and behind `sudo boot-once normal`. The installed boot
target and state versions are captured once in `local-system.json`; updates do
not advance state versions. The personal data disk is mounted only when detected.
Tailscale and diagnostics are enabled by default. Printing/scanning,
including their discovery services, are disabled until
`workstation.printing.enable = true;` is selected.
Backups are enabled when the personal storage disk is configured.

OpenTabletDriver manages the XP-Pen Deco mini7 (original, V2 and W V2)
declaratively via Home Manager (`home/tablet.nix` ->
`~/.config/OpenTabletDriver/settings.json` with `opentabletdriver.service`
auto-reload on change), and activation seeds Xournal++ stylus buttons
(lower button = eraser, upper button = hand) when unset while keeping
`~/.config/xournalpp/settings.xml` writable.

## Recovery

If a switch reports a failure, read the named unit's journal. The old
`desktop-config.service` is removed by this configuration. Exit/re-enter the
graphical session after rebuilding to run the matching desktop binaries.

```sh
systemctl --user --failed
journalctl --user -b -u UNIT_NAME
sudo nixos-rebuild switch --rollback
```

For kernel/NVIDIA upgrades, use `config-apply --boot-only`, reboot, then run
`config-doctor`; choose the previous NixOS boot generation if graphics fail.
Build and validate before changing graphics or display-manager settings. Remote
evaluation cannot test the laptop's displays, tablet or suspend/resume behavior.

## Manual apps and package ownership

Home Manager installs and configures user tools, including the shell integrations,
Git and Kitty. NixOS owns system services and hardware. Fonts are declared
once in the system font list. Logisim Evolution is removed. Wireshark (`system/tools.nix`) captures
without sudo for members of the `wireshark` group through a setcap `dumpcap`
wrapper; log out and back in after the first rebuild. USB capture is off.

Use [Nix profiles](APPS.md) for apps you want outside the declarative config.

## Projects

The system has no compilers, language servers or project tools. Each project
brings its own in a `shell.nix`:

```sh
mkdir -p ~/my-project && cd ~/my-project
newshell          # copies shell.nix and .envrc here and allows them
codium .
```

Uncomment or add the packages you need in `shell.nix` and save. The terminal and
VSCodium pick them up when you enter the folder, and drop them when you leave.
