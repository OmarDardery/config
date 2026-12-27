# NixOS desktop shortcuts

`Mod` is Super. `Mod+Shift+Escape` opens Umbriel's live cheatsheet, including
bindings inherited from upstream. The same physical shortcuts work with English
or Arabic input. Power actions are available from the session menu.

Three rules cover most of it:

- `Mod+arrow` looks in that direction, `Mod+Shift+arrow` takes the window there.
- `Mod+number` goes to a workspace, `Mod+Shift+number` takes the window there.
- `Mod+D` switches the current workspace between tiled and overlapping windows.

The bar shows the launcher, the workspaces and the layout switch on the left;
pinned and running apps in the middle; media while it plays, battery, control
center and clock on the right. What the mouse can do is in
[THEMING.md](THEMING.md#with-the-mouse).

## Apps and shell

| Shortcut | Action |
| --- | --- |
| Mod+Return or Mod+T / Mod+B / Mod+E | Kitty / Zen / Luciole |
| Mod+grave / Mod+Ctrl+Return | Terminal / calculator scratchpad |
| Mod+Ctrl+P / Mod+Ctrl+Shift+P | Start / end presentation mode |
| Mod+I / Mod+Ctrl+E | VSCodium / open this configuration in it |
| Mod+Shift+X | Xournal++ (notes & PDF annotation) |
| Mod+Shift+C | Color picker (Noctalia, copies the color) |
| Mod+Space | Launcher: apps, search and calculator |
| Alt+Tab | Window switcher, most recent first; release Alt to choose |
| Mod+A / Mod+Ctrl+S | Control center / Noctalia settings |
| Mod+V / Mod+N | Clipboard history / notifications |
| Mod+Shift+N / Mod+Ctrl+N | Toggle Do Not Disturb / dismiss active notifications |
| Mod+Alt+L / Mod+Shift+Q | Lock / session and power menu |
| Mod+Alt+W | Wallpaper chooser |
| Mod+Ctrl+Alt+W | Theme settings |
| Mod+Alt+C / Mod+Alt+N | Caffeine / force night light |
| Mod+Alt+P | Cycle power profile |
| Mod+Alt+A / Mod+Alt+B | Audio / Bluetooth controls |
| Mod+Alt+E | Emoji picker |
| Mod+Shift+D / Mod+Alt+M | Display configuration / laptop HDMI mirror |
| Mod+Ctrl+Alt+T | OpenTabletDriver settings (laptop) |
| Mod+Shift+P | Turn displays off |
| Mod+Escape | Toggle shortcut passthrough for the focused app |
| Mod+Ctrl+Shift+R | Reload Umbriel configuration |

Media, microphone, volume and brightness keys remain available while locked.
The power button locks first. `Ctrl+Alt+Delete` opens the session/power menu.

## Workspaces

Five are always there. 6 to 9 appear when you go to them and disappear once they
are empty. Numbers are shared by all screens: an external screen starts on 6, and
`Mod+3` goes to 3 wherever it is.

| Shortcut or gesture | Action |
| --- | --- |
| Mod+1…9 | Go to that workspace; press again to go back |
| Mod+Shift+1…9 | Take the window there |
| Mod+Tab | Last workspace |
| Mod+Comma / Mod+Period, Mod+wheel, three-finger swipe | Previous / next workspace |
| Mod+Shift+Comma / Mod+Shift+Period, Mod+Shift+wheel | Take the window to the previous / next one |
| Mod+Ctrl+O | Send the whole workspace to the other screen |
| Mod+O, four-finger swipe up | Overview; type there to launch an app |
| Mod+Shift+O, three-finger swipe up | Every open window |

## Windows

| Shortcut | Action |
| --- | --- |
| Mod+arrows or Mod+H/J/K/L | Focus left, down, up, right; carries on to the next screen |
| Mod+Shift+arrows or Mod+Shift+H/J/K/L | Move the window that way |
| Mod+Q | Close |
| Mod+F / Mod+Shift+F / Mod+Ctrl+F | Maximize / fullscreen / fill to the screen edges |
| Mod+M / Mod+Shift+M | Hide the window (again: bring it back) / show the hidden ones |
| Mod+G / Mod+P / Mod+C | Float or tile / keep on top / center |
| Mod+Minus/Equal | Narrower / wider |
| Mod+Shift+Minus/Equal | Shorter / taller |
| Mod+R / Mod+Shift+R | Next / previous width: a third, half, two thirds |
| Mod+left-drag / Mod+right-drag | Move / resize from anywhere on the window |

Focus changes on click, keybind or activation, not by hovering.

## Tiled or overlapping

| | Tiled (dwindle), the default | Overlapping (stacking) |
| --- | --- | --- |
| New window | Splits the focused one along its longer side | Opens at its own size |
| Title bar | None, except on floating windows | Minimize, maximize, close |
| Own shortcut | Mod+S turns a split: side by side or on top of each other | Mod+Ctrl+arrows snap to a half, Mod+Ctrl+Backspace undoes it |
| Mouse | Drag a window into another to rearrange | Drag to an edge: half; corner: quarter; top: maximize |
| Mod+arrows | The window in that direction | The next or previous window |

`Mod+D` or the button beside the workspaces switches the current workspace. The
other workspaces keep theirs, until you log out.

## Capture

| Shortcut | Action |
| --- | --- |
| Print / Mod+Shift+S | Capture a region |
| Mod+Shift+A | Capture a region, then draw on it |
| Shift+Print | Capture every screen |
| Ctrl+Print | Capture the focused window |
| Alt+Print | Open the screenshot annotator |

Noctalia takes the screenshots, saves them to Pictures/Screenshots and copies them.

## XP-Pen Deco mini7

The XP-Pen Deco mini7 (all revisions: original, V2, and W V2) is configured
declaratively via Home Manager (`home/tablet.nix` ->
`~/.config/OpenTabletDriver/settings.json`, automatically reloading
`opentabletdriver.service` on changes) with `LinuxArtistMode`, 16:10
aspect-ratio lock, pressure/tilt, and Umbriel's `map_to_focused_output = true`
so dual monitors never stretch pen input. Xournal++ opens maximized and its
stylus barrel buttons are seeded automatically:

| Control | Action |
| --- | --- |
| Pen lower button (`BTN_STYLUS`) | Hold to erase in Xournal++ (Right-click in non-tablet apps) |
| Pen upper button (`BTN_STYLUS2`) | Hold to pan / hand tool in Xournal++ (Middle-click in non-tablet apps) |
| Key 1 / 2 | Undo / redo (`Ctrl+Z` / `Ctrl+Shift+Z`) |
| Key 3 / 4 | Pen / eraser tool in Xournal++ (`Ctrl+Shift+P` / `Ctrl+Shift+E`) |
| Key 5 / 6 | Highlighter / region select in Xournal++ (`Ctrl+Shift+H` / `Ctrl+Shift+G`) |
| Key 7 / 8 | Zoom in / out (`Ctrl+Equal` / `Ctrl+Minus`) |

You can customize pen-button actions any time in Xournal++ Preferences -> Stylus;
custom choices are preserved across rebuilds.

## Kitty

Kitty uses Ctrl+Shift, keeping terminal commands separate from desktop controls.

| Shortcut | Action |
| --- | --- |
| Ctrl+Shift+Enter | New terminal pane in the current directory |
| Ctrl+Shift+D / Ctrl+Shift+Alt+D | Horizontal / vertical split |
| Ctrl+Shift+T / Ctrl+Shift+N | New tab / OS window in the current directory |
| Ctrl+Shift+J/K | Next-previous pane |
| Ctrl+Shift+Z | Focus the current pane with stack layout; press again to return |
| Ctrl+Shift+U | Open a URL using keyboard hints |
| Ctrl+Shift+C/V | Copy-paste |
| Ctrl+Shift+H | Open scrollback in the pager; use `/` to search |
| Ctrl+Shift+PageUp/PageDown | Previous-next tab |
| Ctrl+Shift+W / Ctrl+Shift+Q | Close pane / tab |
| Ctrl+Shift+F5 | Reload configuration |
| Ctrl+Shift+F2 | Edit the shared kitty.conf in VSCodium |

Kitty's command palette exposes remaining built-in actions. Settings and
shortcuts live in `../non-nixos/dotfiles/kitty/kitty.conf`, with NixOS integration
in `home/kitty.nix`. Colours come from Noctalia's generated palette.

## Editor

VSCodium opens text files and projects. `Ctrl+Shift+P` is its command palette.
Claude Code and Google Antigravity are in the side bar; sign in once in each. A
folder with a `shell.nix` and `.envrc` opens with that project's tools, after you
allow it once.
