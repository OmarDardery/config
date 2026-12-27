# The one palette every app follows: matte black, cream text, one blue accent.
# Noctalia reads it as a custom palette and renders each app's colors from it.
rec {
  name = "Matte";

  black = "#000000"; # bar and panels
  desktop = "#0a0a0a"; # empty desktop, login and lock screen
  raised = "#121213"; # cards, title bars, menus
  hover = "#1d1d20";
  line = "#2b2b2f"; # borders and separators
  cream = "#f3ead7";
  creamMuted = "#b3aa98";
  blue = "#6ea8fe"; # 8.7:1 on black
  navy = "#071a38"; # text on blue
  red = "#ff7b72";

  noctalia = {
    version = 2;
    dark = {
      primary = blue;
      on_primary = navy;
      # Neutral on purpose, so blue stays the only accent.
      secondary = "#cfc5b0";
      on_secondary = desktop;
      tertiary = "#a9c8ff";
      on_tertiary = navy;
      error = red;
      on_error = desktop;
      surface = black;
      on_surface = cream;
      surface_container = raised;
      on_surface_variant = creamMuted;
      outline_variant = line;
      inherit hover;
      on_hover = cream;
      terminal = {
        background = desktop;
        foreground = cream;
        cursor = blue;
        cursor_text = desktop;
        selection_bg = "#24405f";
        selection_fg = cream;
        normal = {
          black = "#1d1d20";
          inherit red blue;
          green = "#8fc98a";
          yellow = "#e3bd6b";
          magenta = "#c8a2e8";
          cyan = "#7fc8d0";
          white = "#d9d0bd";
        };
        bright = {
          black = "#77716a";
          red = "#ff9d96";
          green = "#aedda9";
          yellow = "#f0d08c";
          blue = "#98c2ff";
          magenta = "#dabdf2";
          cyan = "#a3dce2";
          white = cream;
        };
      };
    };
  };
}
