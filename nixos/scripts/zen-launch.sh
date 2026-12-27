# Body of the zen-beta launcher in home/zen.nix, which sets profile, apply and zen.
# Asked for another profile: leave everything to Zen.
for argument in "$@"; do
  case "$argument" in
    -P | -p | -profile | --profile | --profile=* | -ProfileManager | --ProfileManager | -CreateProfile | --CreateProfile)
      exec "$zen" "$@"
      ;;
  esac
done
sessions=$profile/zen-sessions.jsonlz4
applied=$profile/.nix-applied
running() {
  [[ -e "$profile/.parentlock" ]] &&
    grep -q ":$(stat -c %i "$profile/.parentlock") " /proc/locks
}
# Once per change to the declared spaces, pins or extension buttons. Zen keeps
# its own copy while it runs, so then this waits for the next start.
if [[ -d "$profile" && "$(cat "$applied" 2>/dev/null || true)" != "$apply" ]] && ! running; then
  if [[ ! -e "$sessions" ]]; then
    # Zen would create this file itself, but too late for its first start.
    empty=$(mktemp)
    printf '{}' >"$empty"
    mozlz4a "$empty" "$sessions" || rm -f -- "$sessions"
    rm -f -- "$empty"
  fi
  output=$(bash "$apply" 2>&1) || true
  case "$output" in
    *"appears to be running"* | *"Failed"* | *"not found"*) printf '%s\n' "$output" >&2 ;;
    *) printf '%s' "$apply" >"$applied" ;;
  esac
fi
# Name the profile: with an old ~/.zen folder, Zen would ignore this one.
exec "$zen" --profile "$profile" "$@"
