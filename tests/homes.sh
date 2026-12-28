#!/usr/bin/env bash
# Applies the home configuration to an empty home folder and to one full of old
# files, and compares. Runs as root, in a mount namespace: the real /home is not touched.
set -euo pipefail
home=$1
[[ "${2:-}" == inside ]] || exec unshare --mount "$BASH" "$0" "$home" inside
mount -t tmpfs none /home
work=$(mktemp -d)

apply() {
  mkdir -p /home/oad/.local/state/nix/profiles # as Nix itself does for a user
  env -u DBUS_SESSION_BUS_ADDRESS HOME=/home/oad USER=oad XDG_RUNTIME_DIR=$work \
    HOME_MANAGER_BACKUP_EXT=bak HOME_MANAGER_BACKUP_OVERWRITE=1 "$home/activate" >"$work/log" 2>&1 ||
    { cat "$work/log"; exit 1; }
}
# Every declared file, with what it says; not what programs or you keep beside them.
declared() {
  (cd "$home/home-files" && find . \( -type f -o -type l \) | sort) | while read -r f; do
    printf '%s ' "$f"
    if [[ -d "/home/oad/$f" ]]; then readlink -f "/home/oad/$f"; else sha256sum <"/home/oad/$f"; fi
  done
}

apply
declared >"$work/empty"
find /home -mindepth 1 -delete

# What the earlier versions of this configuration, and the apps, left behind.
cd "$(mktemp -d)"
mkdir -p /home/oad/{Documents,.config/{noctalia,umbriel,kitty,gtk-3.0,gtk-4.0,xournalpp,VSCodium/User,zen/default},.local/state/noctalia/theme,.zen/old,.vscode-oss/extensions/old}
printf 'essay' >/home/oad/Documents/essay.txt
printf 'my logins' >/home/oad/.config/zen/default/logins.json
printf '[wallpaper.default]\npath = "/home/oad/mountain.jpg"\n' >/home/oad/.local/state/noctalia/settings.toml
for f in noctalia/config.toml umbriel/config.toml kitty/kitty.conf gtk-3.0/gtk.css gtk-4.0/gtk.css \
  kdeglobals xournalpp/settings.xml VSCodium/User/settings.json; do printf 'old' >"/home/oad/.config/$f"; done
ln -s /nix/store/gone "/home/oad/.config/mimeapps.list"
printf 'older' >/home/oad/.config/kdeglobals.bak
apply
declared >"$work/messy"

diff "$work/empty" "$work/messy"
[[ "$(cat /home/oad/Documents/essay.txt /home/oad/.config/zen/default/logins.json)" == 'essaymy logins' ]]
echo "$(wc -l <"$work/empty") files are the same; documents and logins were left alone."
