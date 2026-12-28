playing=$XDG_RUNTIME_DIR/power-policy-gaming

on_charger() {
  local supply
  for supply in /sys/class/power_supply/*; do
    [[ "$(cat "$supply/type" "$supply/online" 2>/dev/null)" == $'Mains\n1' ]] && return 0
  done
  return 1
}

profile() {
  # Unchanged stays unchanged, so nothing flickers.
  [[ "$(powerprofilesctl get)" == "$1" ]] || powerprofilesctl set "$1" || true
}

refresh() {
  local name mode
  # The mode with the current resolution and the closest refresh rate.
  read -r name mode < <(umbriel outputs --json | jq -r --arg model "$MODEL" --argjson hz "$1" '
    first(.[] | select(.model == $model and .enabled)) as $o
    | first($o.modes[] | select(.current)) as $now
    | [$o.modes[] | select(.width == $now.width and .height == $now.height)]
    | min_by(.refresh_mhz - $hz * 1000 | fabs)
    | select(.refresh_mhz != $now.refresh_mhz)
    | "\($o.name) \(.width)x\(.height)@\(.refresh_mhz / 1000)Hz"
  ') || return 0
  wlr-randr --output "$name" --mode "$mode" || true
}

apply() {
  if [[ -e "$playing" ]]; then
    profile performance; refresh "$FAST"
  elif on_charger; then
    profile balanced; refresh "$FAST"
  else
    profile power-saver; refresh "$SLOW"
  fi
}

case "$1" in
  game-start) touch "$playing"; apply ;;
  game-end) rm -f "$playing"; apply ;;
  watch)
    apply
    on_charger && before=yes || before=no
    # Only plugging in or out changes anything; a speed you pick yourself stays.
    udevadm monitor --udev --subsystem-match=power_supply | while read -r _; do
      on_charger && now=yes || now=no
      [[ "$now" == "$before" ]] || { before=$now; apply; }
    done
    ;;
esac
