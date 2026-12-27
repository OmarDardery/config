# Updates

Once a week the system updates itself. Nothing to do unless a notification says so.

1. **GitHub, Friday early morning.** `update-flake.yml` updates `flake.lock` and the
   CachyOS EAC pins on a separate branch and runs the full CI on that commit. Only if
   everything passes does it move `main`, with the repository owner as author.
2. **The laptop.** `config-catch-up` looks for it every two hours, on AC power only.
   It builds in the background at the lowest priority and then switches. With a new
   kernel or NVIDIA driver it becomes the next boot instead, and you are told to
   restart when it suits you.

It never runs on battery or during a game, and stops if either begins. A game is a
GameMode session, a Steam game, or anything running in Wine/Proton.

| Notification | Meaning |
| --- | --- |
| System updated | Done |
| Update ready | Restart to finish |
| Update paused | `~/config` has local changes, or is not on `main`. Commit or undo them |
| New config on GitHub | `main` has more than the weekly update. Open Update System |
| Update failed | The running system is unchanged; one new try a day |

`journalctl -u config-catch-up` has the details. `up` changes `flake.lock`, so it pauses
the weekly update until you commit that or run `git restore flake.lock`.

## Going back

Pick an older entry in the boot menu, or run `sudo nixos-rebuild switch --rollback`.
The last 10 generations are in the menu and are kept for 30 days.

## Good to know

- CI evaluates both hosts and checks their configs. It does not build every package,
  so a build can still fail on the laptop. The running system then stays.
- The service runs as root without asking for a password. It builds `main` from
  GitHub, so whoever can push to `main` can change this system. Keep two-factor
  sign-in on for GitHub.
- GitHub Actions is free for public repositories. If the repository becomes private,
  a weekly run plus normal CI counts against the free minutes.
- To turn it off: `workstation.catchUp.enable = false;` in `nixos/configuration.nix`.
- Run it now: `sudo systemctl start config-catch-up`.
