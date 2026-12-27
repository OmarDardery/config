# Desktop appearance

Flat matte black, cream text, one blue accent. No blur, no glass, nothing on the
desktop, short animations. Windows float and snap by default; `Super+D` switches
a workspace to scrolling.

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
| Zen | Noctalia's community template, imported by both Zen profiles |
| Discord | Not possible: the Flatpak only takes themes with a modified client. It keeps its own dark theme |

The wallpaper is a plain color, and colors never come from it. The wallpaper
picker (`Mod+Alt+W`) still works; the sample pictures are in
`~/.local/share/noctalia/wallpaper-samples/`.

## Bar

Set in `home/noctalia-settings.nix`. Left: launcher, then the focused app's menus.
Middle: pinned and running apps. Right: Claude Duet, Claude sessions and limits, media while
something plays, battery with live watts, control center, clock. Privacy,
recording and unread-notification icons show up only when active.

Apps that publish their menus (most GTK 3 and Qt apps) show the real ones. Others
get a general menu that sends the usual keyboard shortcuts.

## Plugins

Pinned by commit in `pkgs/noctalia-plugins.nix` and loaded from the Nix store, so
they never update themselves.

| Plugin | What to know |
| --- | --- |
| `amancode22/global-menu` | Runs a small Python helper on localhost, with its own Python |
| `lfdominguez/claude-sessions` | Reads Claude Code's sign-in on this machine and sends it to Anthropic to show the limits. Turn it off with `claudeSessions = false` in `home/noctalia-settings.nix` |
| `piero-93/battery-power-management` | Its sudo setup is replaced by the `battery_ctl` group and udev rules in `hardware.nix`. The 80% charge cap is set at boot and can be changed until the next one |
| `noctalia/screen_recorder` | Uses `gpu-screen-recorder`; records the focused screen |

## Zen and Claude Duet

`home/zen.nix` declares the spaces (Uni, Build, Homelab, Fun), their pinned
sites, uBlock Origin and the theme.

- Spaces and pins are only written while Zen is closed; `build` warns when it is
  open. Zen creates the file that holds them on its first start, so on a new
  install open Zen once, close it, and run `build` again.
- `Alt+1` to `Alt+4` switch space. `Ctrl+S` toggles compact mode.
- Claude Duet (`Mod+Alt+D`, or the chat icon in the bar) is a second Zen profile
  in an Umbriel scratchpad. It starts the first time you open it and keeps its
  own sign-in. If a link opens a second tab, the sidebar appears so it can be
  closed. To stop it completely, close its window.

## With the mouse

| To do | Click |
| --- | --- |
| Wi-Fi, Bluetooth, sound, night light | Control center |
| Power mode, charge limit | Battery |
| Record the screen | Control center → Record |
| Screenshot, color picker | Launcher → Screenshot, Color Picker |
| Install or remove an app | Launcher → Bazaar (Flatpak) |
| Update everything now | Launcher → Update System (asks for your password) |

## Settings changed by hand

GUI overrides in `~/.local/state/noctalia/settings.toml` take precedence over the
base config. Reset an individual setting through Noctalia when you want to return
to the declarative value. Existing overrides and personal wallpapers are not
automatically deleted or reconciled during rebuilds.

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

On NixOS, stacking is the initial layout with scrolling available via `Super+D`
(standalone non-NixOS defaults to dwindle). Title bars respect application
decoration preferences, and stacking supports edge/corner drop zones. Noctalia's
upstream Umbriel palette template supplies matching title-bar colors.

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
