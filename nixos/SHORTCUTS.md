# NixOS desktop shortcuts

`Mod` is Super. `Mod+Shift+Escape` opens Umbriel's live cheatsheet, including
bindings inherited from upstream. The same physical shortcuts work with English
or Arabic input. Power actions are available from the session menu.

Open `Mod+O` and type to launch applications directly from the overview.

The desktop follows macOS conventions: a translucent menu bar at the top (⌘
menu/Spotlight and the focused app—or `Desktop` on an empty
workspace—on the left; a taskbar in the middle with Luciole, Brave Origin, Discord,
Xournal++, Zed, Kitty, Writer and Steam pinned, followed by other running apps;
then Now Playing while media plays, privacy dots, tray, keyboard layout,
volume, Bluetooth, Wi-Fi, battery, notifications, Control Center and the clock
on the right), and translucent title bars with minimize/maximize/close buttons
on the right (close-only on modal dialogs). There is no dock. Super+Space and
the ⌘ button open the same app grid (type to search apps, actions, or
calculations).
Clicking the Wi-Fi, Bluetooth or volume icon opens Control Center; clicking the
clock opens notifications. KDE Connect sits in the menu-bar tray. Luciole opens
in Column (Miller) view with Quick Look (`Space`) and `Ctrl+1`/`2`/`3` for
Grid/List/Column views. An empty workspace shows clock, weather and calendar
widgets. Rest the pointer in the top-left corner, or swipe up with three fingers,
for Mission Control (every open window, with the workspaces along the top). Swipe
sideways with three fingers to change workspace, or up with four fingers for the
workspace overview. Two-finger click opens context menus.

## Apps and shell

| Shortcut | Action |
| --- | --- |
| Mod+T / Mod+B / Mod+E | Kitty / Brave Origin / Luciole |
| Mod+grave / Mod+Ctrl+Return | Terminal / calculator scratchpad |
| Mod+Ctrl+P / Mod+Ctrl+Shift+P | Start / end presentation mode |
| Mod+I / Mod+Ctrl+E | Zed / edit the Nix configuration tree |
| Mod+Shift+X | Xournal++ (notes & PDF annotation) |
| Mod+Shift+C | Color picker (Noctalia, copies the color) |
| Mod+Space | Spotlight: app launcher, search and calculator |
| Mod+Tab / Alt+Tab | App switcher (most recent first); release the modifier to activate |
| Mod+A / Mod+Ctrl+S | Control center / Noctalia settings |
| Mod+V / Mod+N | Clipboard history / notifications |
| Mod+Shift+N / Mod+Ctrl+N | Toggle Do Not Disturb / dismiss active notifications |
| Mod+Alt+L / Mod+Shift+Q | Lock / session and power menu |
| Mod+Alt+W / Mod+Alt+D | Wallpaper chooser / light-dark theme |
| Mod+Ctrl+Alt+W | Theme settings: wallpaper palette algorithm |
| Mod+Alt+C / Mod+Alt+N | Caffeine / force night light |
| Mod+Alt+P | Cycle power profile |
| Mod+Alt+A / Mod+Alt+B | Audio / Bluetooth controls |
| Mod+Alt+E | Emoji picker |
| Mod+Shift+D / Mod+Shift+M | Display configuration / laptop HDMI mirror |
| Mod+Ctrl+Alt+T | OpenTabletDriver settings (laptop) |
| Mod+Shift+P | Turn displays off |
| Mod+Escape | Toggle shortcut passthrough for the focused app |
| Mod+Ctrl+Shift+R | Reload Umbriel configuration |

Media, microphone, volume and brightness keys remain available while locked.
The power button locks first. `Ctrl+Alt+Delete` opens the session/power menu.

## Windows and layouts

Stacking is the default overlapping, freely resizable desktop layout, like macOS.
Scrolling is the optional niri-like layout: windows form columns on an endless
strip. Workspaces sit side by side, so that strip runs from top to bottom. Only
floating windows can be minimized.

| Shortcut or gesture | Action |
| --- | --- |
| Drag title bar | Move a window |
| Drag edge or corner | Resize a floating window |
| Super + left-drag | Move from anywhere on a window |
| Super + right-drag | Resize from anywhere on a window |
| Double-click title bar / double Super + right-click | Maximize or restore |
| Drag to side or bottom edge / corner | Snap to half / quarter of the available screen |
| Drag to top edge | Maximize |
| Mod+Ctrl+Left/Right | Snap to the left or right half |
| Mod+Ctrl+Up / Mod+Ctrl+Down | Maximize or restore / undo the snap |
| Mod+C | Center the window |
| Mod+F | Maximize or restore |
| Mod+Shift+F / Mod+Ctrl+F | Fullscreen |
| Mod+Ctrl+M | Maximize to the screen edges |
| Mod+H / Mod+M / Mod+Alt+M | Hide (minimize) / minimize / restore last minimized |
| Mod+Minus/Equal | Decrease/increase width 5% |
| Mod+Shift+Minus/Equal | Decrease/increase height 5% |
| Mod+Alt+1 / Mod+Alt+2 | Scrolling / stacking |
| Mod+D | Toggle scrolling and stacking |
| Mod+Ctrl+H/L, Mod+Ctrl+J/K | Scrolling: move the column / the window inside it |
| Mod+Ctrl+C | Scrolling: center the column |
| Mod+Left/Right, Mod+L | Focus horizontal neighbor |
| Mod+J/K | Focus vertical neighbor |
| Mod+Alt+Left/Right | Focus tabs |
| Mod+W | Toggle tabs |
| Mod+1…9 / Mod+Ctrl+1…9 | Switch workspace / move window group |
| Mod+Up/Down | Previous/next workspace |
| Mod+Ctrl+Tab | Last workspace |
| Mod+Shift+arrows | Focus another monitor |
| Mod+Q | Close |
| Mod+O / Mod+Shift+O | Workspace overview / Mission Control (all windows) |

Focus changes only on click, keybind or activation; hovering over a window does
not focus it.
Mouse resizing and snapping are built into Umbriel.

## Capture

| Shortcut | Action |
| --- | --- |
| Print / Mod+Shift+S / Mod+Shift+4 | Capture a region |
| Mod+Shift+A | Capture a region, then draw on it |
| Shift+Print / Mod+Shift+3 | Capture every screen |
| Ctrl+Print | Capture the focused window |
| Alt+Print / Mod+Shift+5 | Open the screenshot annotator |

Noctalia takes the screenshots, saves them to Pictures/Screenshots and copies them.

Mod+Shift+3/4/5 replace Umbriel's built-in "move to workspace and follow" for
those three numbers; Mod+Ctrl+3/4/5 still move a window there.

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
| Ctrl+Shift+F2 | Edit the shared kitty.conf in a Neovim overlay |

Kitty's command palette exposes remaining built-in actions. Settings and
shortcuts live in `../non-nixos/dotfiles/kitty/kitty.conf`, with NixOS integration
in `home/kitty.nix`. Colours come from Noctalia's generated palette.

## Editors and Jupyter Notebooks

Zed runs in vim mode with Nix support (`nixd`, `nixfmt`); its command palette is
`Ctrl+Shift+P`. Neovim (LazyVim) uses a transparent TokyoNight theme over
Kitty's Noctalia backdrop, Treesitter, Nix-supplied LSPs/formatters (`nixd`,
`basedpyright`, `ruff`, `lua_ls`, `bashls`, `taplo`, `marksman`), and built-in
Jupyter Notebook support (`jupytext.nvim` opens `.ipynb` as `# %%` Python cells,
`molten-nvim` runs kernels, and `image.nvim` renders plots inline in Kitty):

| Shortcut | Action |
| --- | --- |
| `<leader>ji` / `<leader>jS` | Initialize (`python3` or active venv) / stop Jupyter kernel |
| `<leader>jc` / `<leader>jl` / `<leader>jv` | Run `# %%` cell / line / visual selection |
| `<leader>jr` / `<leader>jR` | Re-run current cell / all cells |
| `<leader>jo` / `<leader>jh` / `<leader>js` | Focus / hide / show cell output popup |
| `<leader>jd` / `<leader>jx` | Delete output / interrupt running kernel |
| `]j` / `[j` | Jump to next / previous `# %%` cell |
