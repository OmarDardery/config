# My laptop

NixOS on an ASUS TUF A14, with [Umbriel](https://github.com/noctalia-dev/umbriel) for windows and [Noctalia](https://github.com/noctalia-dev/noctalia) for the bar. Everything is declared here: the same files always give the same system, whatever was on the laptop before.

| Command | What it does |
| --- | --- |
| `build` | Applies this folder. Changes no versions |
| `up` | Gets new versions of everything, then applies them |
| `boot-normal` | Restarts once into the normal kernel instead of Fortnite's |
| `newshell` | Adds a `shell.nix` to the project you are in |

If a build goes wrong, pick an older entry in the boot menu.

## Where things are

| To change | Open |
| --- | --- |
| Which apps are installed, and how they are set up | `nixos/apps/`, one file per purpose |
| Windows, workspaces, shortcuts | `nixos/desktop/umbriel.nix` |
| Bar, launcher, notifications, lock screen, sleep | `nixos/desktop/noctalia.nix` |
| Colors and fonts, everywhere at once | `nixos/look.nix` |
| Power, network, backups, updates | `nixos/system/` |
| Fortnite's signed kernel | `nixos/eac/` |

To add an app, put its name in the list of the file it fits, then run `build`. Names: [search.nixos.org](https://search.nixos.org/packages).

Changes made in Noctalia's own settings window last until you log out; put the ones you like in `noctalia.nix`.

## Shortcuts

`Super` goes there or opens it, `Super+Shift` takes the window along, `Super+Ctrl` changes its size. `Super+/` shows them all.

| Keys | Action |
| --- | --- |
| `Super+Space` | Find apps, files, and do sums |
| `Super+Return` `B` `E` `I` `X` | Terminal, browser, files, code, notes |
| `Super+A` `N` `V` `.` | Control center, notifications, clipboard, emoji |
| `Super+1`–`5` | Go to a workspace; `6` is the second screen |
| `Super+arrows` or `H J K L` | Go to the window beside this one |
| `Super+Q` `F` `G` | Close, maximize, float; `Super+Shift+P` keeps on top |
| `Super+D` | Tile or overlap windows on this workspace |
| `Super+S` `R` | Turn the split, change the width in steps |
| `Super+M` | Put-away windows; `Super+Shift+M` puts one away |
| `` Super+` `` | Drop-down terminal |
| `Super+Tab` `O` | Last workspace, overview |
| `Print` | Screenshot of an area; `Shift+Print` of everything |
| `Super+Shift+R` | Start or stop recording the screen |
| `Super+P` | Projector: same on both, extend, one screen only, or wireless |
| `Alt+Shift` | English or Arabic |
| `Super+Escape` | Lock |

Tablet keys, from the top: undo, redo, pen, eraser, highlighter, select, zoom in, zoom out. Hold the pen's first button to erase and the second to move the page.

## Phone

KDE Connect works over Tailscale only, never over the Wi-Fi you are on. Set it up once:

1. On the laptop, run `tailscale up` and sign in. After that it is always on.
2. On the phone, turn on Tailscale with the same account.
3. In the phone's KDE Connect, open the menu, choose **Add devices by IP**, and add `nixos`, or the laptop's address from `tailscale ip -4`.
4. Pair, and allow notifications, SMS and contacts on the phone if you want them in the bar.

## Two files only this laptop has

`nixos/hardware-configuration.nix` and `nixos/local-system.json` say which disk to start from and how. Without them nothing builds, on purpose. Commit them once, so a new installation has them too:

```sh
cd ~/config && git add nixos/hardware-configuration.nix nixos/local-system.json && git commit -m "Add this laptop's disks" && git push
```

They hold disk IDs, no passwords.

## Good to know

- **Backups**: the home folder, daily, to the second disk. `sudo restic-home snapshots` lists them, `sudo restic-home restore latest --target /tmp/restored` gets files back. Keep a copy of `/var/lib/restic/home.password` elsewhere: without it they cannot be read.
- **Wireless screens**: Miracast only, the kind Windows uses. Chromecasts may appear in the list but cannot play: the firewall stops them.
- **Weekly update**: GitHub tests new versions on Fridays. The laptop builds them while charging and uses them from the next start.
- **Not in here**: sign-ins, browser history, game files, saves, and what Flatpaks store. Backups cover most of it, not the game files.
- **Fortnite**: needs Secure Boot with CachyOS's certificate, set up once. The guide for that is in [an earlier version](https://github.com/OmarDardery/config/blob/7e5b884/nixos/EAC.md).
