#!/usr/bin/env bash
# Measure battery drain and what causes it, then compare two runs. Read-only.
#   battery-check before    # unplugged, desktop idle
#   battery-check after     # same brightness, same open apps
#   battery-check           # show both
set -euo pipefail
minutes="${BATTERY_CHECK_MINUTES:-5}"
sys="${BATTERY_CHECK_SYS:-/sys}"
proc="${BATTERY_CHECK_PROC:-/proc}"
dir="${XDG_STATE_HOME:-$HOME/.local/state}/battery-check"

read_file() { cat -- "$1" 2>/dev/null || echo "${2:-?}"; }

show() {
  local before="$dir/before" after="$dir/after"
  [[ -r "$before" ]] || before=/dev/null
  [[ -r "$after" ]] || after=/dev/null
  awk -F '\t' '
    FILENAME == ARGV[1] { b[$1] = $2 }
    FILENAME == ARGV[2] { a[$1] = $2 }
    !($1 in seen) && $1 !~ /^top/ { seen[$1]; order[++n] = $1 }
    END {
      printf "%-28s %16s %16s\n", "", "before", "after"
      for (i = 1; i <= n; i++) {
        k = order[i]
        printf "%-28s %16s %16s\n", k, (k in b ? b[k] : "-"), (k in a ? a[k] : "-")
      }
    }' "$before" "$after"
  local run
  for run in before after; do
    [[ -r "$dir/$run" ]] || continue
    printf '\nMost CPU time, %s:\n' "$run"
    awk -F '\t' '/^top/ { printf "  %s\n", $2 }' "$dir/$run"
  done
}

case "${1:-show}" in
  show) show; exit 0 ;;
  before | after) label=$1 ;;
  *) echo 'Usage: battery-check [before|after]' >&2; exit 2 ;;
esac

battery=
for supply in "$sys"/class/power_supply/*; do
  [[ "$(read_file "$supply/type")" == Battery && "$(read_file "$supply/scope")" != Device ]] || continue
  battery=$supply
  break
done
[[ -n "$battery" ]] || { echo 'No battery found.' >&2; exit 1; }
discharging() { [[ "$(read_file "$battery/status")" == Discharging ]]; }
discharging || { echo 'Unplug the charger first, wait a minute, then run this again.' >&2; exit 1; }

milliwatts() {
  if [[ -r "$battery/power_now" ]]; then
    awk '{ print int($1 / 1000) }' "$battery/power_now"
  else
    echo $(($(<"$battery/current_now") * $(<"$battery/voltage_now") / 1000000000))
  fi
}
gpu=
for card in "$sys"/bus/pci/devices/*; do
  [[ "$(read_file "$card/vendor")" == 0x10de && "$(read_file "$card/class")" == 0x03* ]] && gpu=$card
done
gpu_time() { if [[ -z "$gpu" ]]; then echo 0; else read_file "$gpu/power/$1" 0; fi; }
stat_of() { awk -v key="$1" '$1 == key { print $2 }' "$proc/stat"; }
# CPU ticks per program, including the short-lived ones it started and waited for.
cpu_times() {
  find "$proc" -maxdepth 2 -path "$proc/[0-9]*/stat" -exec cat {} + 2>/dev/null | awk '{
    match($0, /\(.*\)/); name = substr($0, RSTART + 1, RLENGTH - 2)
    split(substr($0, RSTART + RLENGTH + 1), f, " ")
    print substr($0, 1, RSTART - 2) "\t" name "\t" f[12] + f[13] + f[14] + f[15]
  }' || true
}

seconds=$(awk -v m="$minutes" 'BEGIN { print int(m * 60) }')
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
echo "Measuring for $minutes minutes. Leave the laptop alone until it is done."
cpu_times > "$tmp/start"
ctxt=$(stat_of ctxt) forks=$(stat_of processes)
awake=$(gpu_time runtime_active_time) asleep=$(gpu_time runtime_suspended_time)
start=$SECONDS total=0 samples=0
while ((SECONDS - start < seconds)); do
  sleep "${BATTERY_CHECK_STEP:-5}"
  discharging || { echo 'The charger was plugged in; nothing was saved.' >&2; exit 1; }
  total=$((total + $(milliwatts))) samples=$((samples + 1))
done
elapsed=$((SECONDS - start))
((elapsed > 0)) || elapsed=1
awake=$(($(gpu_time runtime_active_time) - awake)) asleep=$(($(gpu_time runtime_suspended_time) - asleep))
ctxt=$(($(stat_of ctxt) - ctxt)) forks=$(($(stat_of processes) - forks))
cpu_times > "$tmp/end"

brightness='?'
for light in "$sys"/class/backlight/*; do
  [[ -r "$light/brightness" ]] || continue
  brightness="$((100 * $(<"$light/brightness") / $(<"$light/max_brightness")))%"
done
full=$(read_file "$battery/energy_full" 0)
mkdir -p -- "$dir"
{
  awk -v t="$total" -v n="$samples" -v full="$full" 'BEGIN {
    w = t / n / 1000
    printf "Average draw\t%.1f W\n", w
    if (full > 0 && w > 0) printf "Full charge would last\t%.1f h\n", full / 1000000 / w
  }'
  printf 'Screen brightness\t%s\n' "$brightness"
  printf 'Power mode\t%s\n' "$(powerprofilesctl get 2>/dev/null || echo '?')"
  if [[ -z "$gpu" ]]; then
    printf 'NVIDIA GPU asleep\tno GPU\n'
  elif ((awake + asleep > 0)); then
    printf 'NVIDIA GPU asleep\t%d%%\n' $((100 * asleep / (awake + asleep)))
  else
    printf 'NVIDIA GPU asleep\t?\n'
  fi
  printf 'Task switches per second\t%d\n' $((ctxt / elapsed))
  printf 'Programs started per minute\t%d\n' $((forks * 60 / elapsed))
  awk -F '\t' -v s="$elapsed" -v hz="$(getconf CLK_TCK)" '
    FNR == NR { old[$1 $2] = $3; next }
    ($1 $2) in old { used[$2] += $3 - old[$1 $2] }
    END { for (p in used) if (used[p] > 0) printf "%.2f\t%s\n", 100 * used[p] / hz / s, p }
  ' "$tmp/start" "$tmp/end" | sort -rn | head -8 | awk -F '\t' '{ printf "top%d\t%5.2f%%  %s\n", NR, $1, $2 }'
} > "$dir/$label"
show
