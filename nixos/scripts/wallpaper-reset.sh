# Part of noctalia-start in home/noctalia.nix, which sets state and declared.
# Runs before Noctalia, which would write its own copy back. Forgets the saved
# wallpaper once per declared one, so a picture you pick later stays.
saved=$state/settings.toml
marker=$state/declared-wallpaper
if [[ -f "$saved" && "$(cat "$marker" 2>/dev/null || true)" != "$declared" ]]; then
  temporary=$(mktemp "$state/.settings.XXXXXX")
  # Drops the saved picture for every screen and a saved rotation; keeps the rest.
  if awk '
    /^[[:space:]]*\[/ {
      table = $0
      gsub(/[[:space:]]/, "", table)
      picture = table ~ /^\[wallpaper\.(default|last|monitors\..*)\]/
      rotation = table ~ /^\[wallpaper\.automation\]/
    }
    picture && /^[[:space:]]*path[[:space:]]*=/ { next }
    rotation && /^[[:space:]]*enabled[[:space:]]*=/ { next }
    { print }
  ' "$saved" >"$temporary"; then
    cp -p -- "$saved" "$saved.before-wallpaper-reset"
    mv -f -- "$temporary" "$saved"
  else
    rm -f -- "$temporary"
  fi
fi
mkdir -p -- "$state"
printf '%s' "$declared" >"$marker"
