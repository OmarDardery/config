# Weekly catch-up: apply the lock file update that CI tested and put on main.
# Runs as root in the background. It builds its own copy of main, never the
# files in the home folder, and keeps the running system if anything fails.
user="${CATCH_UP_USER:?}"
checkout="${CATCH_UP_CHECKOUT:?}"
url="${CATCH_UP_URL:?}"
host="${CATCH_UP_HOST:?}"
state="${STATE_DIRECTORY:-/var/lib/config-catch-up}"
local_files="${CATCH_UP_LOCAL_FILES:-/etc/config-catch-up}"
profile="${CATCH_UP_PROFILE:-/nix/var/nix/profiles/system}"
booted="${CATCH_UP_BOOTED:-/run/booted-system}"
power_supply_dir="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
poll="${CATCH_UP_POLL:-15}"
uid=$(id -u "$user")
runtime="${CATCH_UP_RUNTIME_DIR:-/run/user/$uid}"
clone="$state/main"
source="$state/source"
# `build` rewrites this file by itself, so a change here is not a local edit.
pins=nixos/pkgs/cachyos-eac.json

as_user() {
  runuser -u "$user" -- env HOME="$(dirname -- "$checkout")" XDG_RUNTIME_DIR="$runtime" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus" "$@"
}
user_git() { as_user git -C "$checkout" "$@"; }

# Notices wait in a file until someone is logged in to see them.
deliver() {
  [[ -s "$state/notice" && -S "$runtime/bus" ]] || return 0
  local urgency title body
  { read -r urgency; read -r title; read -r body; } < "$state/notice"
  if as_user notify-send -a 'Weekly update' -i system-software-update -u "$urgency" "$title" "$body"; then
    rm -f -- "$state/notice"
  fi
}
notice() { printf '%s\n%s\n%s\n' "$@" > "$state/notice"; printf '%s: %s\n' "$2" "$3"; deliver; }
# The same notice about the same commit is shown once.
notice_once() {
  [[ "$(cat -- "$state/noticed" 2>/dev/null)" != "$target $2" ]] || return 0
  printf '%s %s\n' "$target" "$2" > "$state/noticed"
  notice "$@"
}

on_ac() {
  local supply battery=false
  for supply in "$power_supply_dir"/*; do
    [[ -r "$supply/type" ]] || continue
    case "$(<"$supply/type")" in
      Mains) [[ ! -r "$supply/online" || "$(<"$supply/online")" != 1 ]] || return 0 ;;
      Battery) battery=true ;;
    esac
  done
  [[ "$battery" == false ]] # A desktop has no battery.
}
gaming() {
  [[ -e "$runtime/power-policy-gaming" ]] \
    || pgrep -u "$user" -f 'SteamLaunch AppId=|wineserver|gamescope' >/dev/null
}
good_moment() { on_ac && ! gaming; }

failed() {
  printf '%s\n' "$target" > "$state/failed"
  notice_once critical 'Update failed' "$1 Your system is unchanged. Details: journalctl -u config-catch-up"
  exit 0
}

deliver
good_moment || { echo 'On battery or in a game; trying again later.'; exit 0; }

target=$(git ls-remote "$url" refs/heads/main | cut -f1)
[[ "$target" =~ ^[0-9a-f]{40}$ ]] || { echo 'GitHub is not reachable; trying again later.'; exit 0; }
head=$(user_git rev-parse HEAD)
[[ "$head" != "$target" ]] || { echo 'Already up to date.'; exit 0; }
# Try a commit that failed again after a day, not every time.
if [[ "$(cat -- "$state/failed" 2>/dev/null)" == "$target" ]] && [[ -n "$(find "$state/failed" -mmin -1200)" ]]; then
  echo 'This update failed today; trying again tomorrow.'; exit 0
fi

[[ -d "$clone" ]] || git clone --quiet --bare -- "$url" "$clone"
git -C "$clone" fetch --quiet "$url" +refs/heads/main:refs/heads/main
target=$(git -C "$clone" rev-parse refs/heads/main)

changes=$(user_git status --porcelain --untracked-files=normal -- . ":(exclude)$pins")
branch=$(user_git rev-parse --abbrev-ref HEAD)
if [[ -n "$changes" || "$branch" != main ]] || ! git -C "$clone" merge-base --is-ancestor "$head" "$target" 2>/dev/null; then
  notice_once normal 'Update paused' "$checkout has local changes. Commit or undo them and it continues by itself."
  exit 0
fi
# Only the weekly lock update applies itself. Anything else is yours to rebuild.
if [[ -n "$(git -C "$clone" diff --name-only "$head" "$target" -- . ':(exclude)flake.lock' ":(exclude)$pins")" ]]; then
  notice_once normal 'New config on GitHub' 'main has more than the weekly update. Open Update System to apply it.'
  exit 0
fi

rm -rf -- "$source"
mkdir -p -- "$source"
git -C "$clone" archive "$target" | tar -x -C "$source"
# This machine's hardware and account, as of the last rebuild you did.
cp -- "$local_files"/* "$source/nixos/"
flake="path:$source"
nix=(nix --extra-experimental-features 'nix-command flakes')
if [[ "${CATCH_UP_EAC:-false}" == true ]]; then
  (cd -- "$source" && "${nix[@]}" run --no-write-lock-file "$flake#eac-update") \
    || echo 'Could not refresh the CachyOS pins; using the committed ones.'
fi

"${nix[@]}" build --no-write-lock-file --out-link "$state/result" \
  "$flake#nixosConfigurations.$host.config.system.build.toplevel" &
build=$!
while kill -0 "$build" 2>/dev/null; do
  if ! good_moment; then
    kill "$build" 2>/dev/null || true
    wait "$build" || true
    echo 'Unplugged or a game started; continuing later.'
    exit 0
  fi
  sleep "$poll"
done
wait "$build" || failed 'The new version could not be built.'
good_moment || { echo 'Built; applying it later.'; exit 0; }

new=$(readlink -f -- "$state/result")
old=$(readlink -f -- "$profile")
# Booted into NixOS (EAC): stay on its kernel, modules and lockdown settings.
variant=
[[ "$(uname -r)" != *-cachyos-eac* ]] || variant=/specialisation/eac
# A new kernel or NVIDIA driver only works after a restart, so leave the running
# system alone and make it the next boot.
action=switch
for part in kernel kernel-modules; do
  [[ "$(readlink -f -- "$new$variant/$part")" == "$(readlink -f -- "$booted/$part")" ]] || action=boot
done
[[ "$action" == switch ]] || variant=
activate() { nix-env --profile "$profile" --set "$1" && "$1$variant/bin/switch-to-configuration" "$action"; }
if ! activate "$new"; then
  activate "$old" || echo 'The previous version reported errors while coming back.'
  failed 'The new version could not be applied, so the previous one was put back.'
fi

rm -f -- "$state/failed"
user_git checkout --quiet -- "$pins"
user_git fetch --quiet "$url" "+$target:refs/remotes/origin/main" \
  && user_git merge --quiet --ff-only "$target" \
  || echo "Applied, but $checkout could not be moved forward."
if [[ "$action" == boot ]]; then
  notice normal 'Update ready' 'Restart when it suits you to finish. The previous version stays in the boot menu.'
else
  notice low 'System updated' 'The previous version stays in the boot menu.'
fi
