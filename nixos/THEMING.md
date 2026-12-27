# Desktop appearance

Flat matte black, cream text, one blue accent. No blur, no glass, nothing on the
desktop, short animations. Windows tile by default; `Super+D` switches a workspace
to overlapping windows.

## One palette

`home/palette.nix` is the only place colors are declared. Change a color there
and rebuild; Noctalia renders it into every app:

| App | How it gets the colors |
| --- | --- |
| Bar, panels, lock screen, login screen | Noctalia custom palette (login: appearance sync) |
| GTK 3 and 4 | Noctalia template; GTK 3 uses `adw-gtk3-dark` so both match |
| Qt | KDE color scheme from Noctalia |
| btop, Luciole | Noctalia's built-in templates |
| Kitty, Umbriel | Noctalia's templates, written to a file each app includes |
| VSCodium | Noctalia's community template, loaded by a one-file theme extension |
| Zen | Noctalia's community template, imported by its profile |
| Discord | Not possible: the Flatpak only takes themes with a modified client. It keeps its own dark theme |

The wallpaper is a plain color, and colors never come from it. The wallpaper
picker (`Mod+Alt+W`) still works; the sample pictures are in
`~/.local/share/noctalia/wallpaper-samples/`. A picture you pick stays until the
color in `home/palette.nix` changes. The first login after such a change forgets
it, along with a saved rotation (`scripts/wallpaper-reset.sh`).

The cursor is Bibata Ice and the icons are Papirus Dark (`home/desktop.nix`; the
login screen's cursor is in `system/desktop.nix`).

## Bar

Set in `home/noctalia-settings.nix`. Left: launcher, workspaces, layout switch.
Middle: pinned and running apps. Right: media while something plays, battery with
live watts, control center, clock. Privacy, recording and unread-notification
icons show up only when active.

## Plugins

Pinned by commit in `pkgs/noctalia-plugins.nix` and loaded from the Nix store, so
they never update themselves.

| Plugin | What to know |
| --- | --- |
| `lfdominguez/claude-sessions` | Reads Claude Code's sign-in on this machine and sends it to Anthropic to show the limits. Off; turn it on with `claudeSessions = true` in `home/noctalia-settings.nix` |
| `piero-93/battery-power-management` | Its sudo setup is replaced by the `battery_ctl` group and udev rules in `hardware.nix`. The 80% charge cap is set at boot and can be changed until the next one |
| `noctalia/screen_recorder` | Uses `gpu-screen-recorder`; records the focused screen |

## Zen

`home/zen.nix` declares the spaces (Uni, Build, Homelab, Fun), their pinned
sites, uBlock Origin and the theme.

- Spaces and pins are written when Zen starts (`scripts/zen-launch.sh`), once per
  change. If Zen was open during a rebuild, they appear the next time you start it.
- Zen always uses `~/.config/zen/default`. An old `~/.zen` folder would otherwise
  make it ignore all of this; it is left in place, unused.
- A space you make by hand goes at the next change; tabs you pin yourself stay.
- `Alt+1` to `Alt+4` switch space. `Ctrl+S` toggles compact mode.

## With the mouse

| To do | Click |
| --- | --- |
| Go to a workspace | Its number in the bar, or scroll there |
| Tile or overlap windows | The button beside the workspaces |
| Wi-Fi, Bluetooth, sound, night light | Control center |
| Power mode, charge limit | Battery |
| Record the screen | Control center → Record |
| Screenshot, color picker | Launcher → Screenshot, Color Picker |
| Update everything now | Launcher → Update System (asks for your password) |

## Settings changed by hand

GUI overrides in `~/.local/state/noctalia/settings.toml` take precedence over the
base config. Reset an individual setting through Noctalia when you want to return
to the declarative value. Apart from the wallpaper, rebuilds never touch them.

Validate using the versions installed by the flake:

```sh
umbriel config validate -c ~/.config/umbriel/config.toml
noctalia config validate ~/.config/noctalia/config.toml
luciole config validate ~/.config/luciole/config.toml
```

## Documentation review (2026-11-03)

Reviewed the current [Umbriel layout](https://docs.noctalia.dev/umbriel/layout/),
[appearance](https://docs.noctalia.dev/umbriel/appearance/) and
[Noctalia configuration](https://docs.noctalia.dev/noctalia/configuration/) docs.
The compositor and shell revisions, along with their matching portals/package
sets, are refreshed in `flake.lock`; the host Nixpkgs input stays unchanged.
Umbriel now tracks upstream through its lock instead of an immovable URL commit,
so `up` can refresh it too.

On NixOS and elsewhere, dwindle is the initial layout, with stacking available via
`Super+D`. Title bars respect application decoration preferences, and stacking
supports edge/corner drop zones. Noctalia's upstream Umbriel palette template
supplies matching title-bar colors.

Noctalia Greeter uses greetd with the same Umbriel session. Appearance Auto-Sync
is enabled for the NixOS desktop, with a narrowly authorized Polkit helper for
wallpaper/palette sync (the greeter TOML keeps administrator-controlled defaults).
The greeter shows the desktop's plain background behind a centered clock. Its
declarative settings leave palette, scheme, wallpaper path and font unset, so
they follow Noctalia through the sync. After the
first login, open Noctalia **Settings → Security → Noctalia Greeter → Sync Now**
once to transfer the desktop look immediately. Later wallpaper/palette/font
changes automatically synchronize.

The declarative config/runtime-state split and optional palette includes still
match the current docs. Keep GUI overrides in state: resetting a changed setting in the UI
is preferable to introducing another configuration rewrite service.

For native installs, update Umbriel and Noctalia with the distro package manager
before using newly introduced options. Standalone Home Manager manages apps and dotfiles; the distro still supplies
the compositor and shell. Run both validators after native package updates; CI checks the NixOS and
native files against the locked binaries.
