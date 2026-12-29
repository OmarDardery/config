# One look for everything: matte black, cream text, thin navy lines, one blue accent.
# A cream border is where you are; blue fills mark what is on; red only marks trouble.
rec {
  font = "Inter";
  mono = "JetBrainsMono Nerd Font";
  radius = 8;
  gap = 8;

  black = "#000000"; # bar and panels
  desktop = "#0a0a0a"; # empty desktop, terminal, login and lock screen
  raised = "#121213"; # cards, menus, title bars
  hover = "#1d1d20";
  active = "#2b2b2f"; # selected tab or row
  line = "#1b3a66"; # borders
  cream = "#f3ead7";
  muted = "#b3aa98"; # second-rank text
  faint = "#857e75"; # line numbers, empty workspaces
  blue = "#6ea8fe";
  navy = "#071a38"; # text on blue
  selection = "#24405f";
  red = "#ff7b72";
  green = "#8fc98a";
  yellow = "#e3bd6b";
  magenta = "#c8a2e8";
  cyan = "#7fc8d0";

  # The laptop's own screen.
  screen = rec {
    make = "BOE";
    model = "NE140QDM-NX7";
    output = "${make} ${model} Unknown";
    mode = "2560x1600";
    scale = 1.6;
    width = 1600; # after scaling
    height = 1000;
    refresh = 165;
    refreshOnBattery = 60;
  };

  # The same colors in Noctalia's format; it passes them on to GTK, Qt, btop and Luciole.
  noctalia = {
    version = 2;
    dark = {
      primary = blue;
      on_primary = navy;
      secondary = "#cdc9c1";
      on_secondary = desktop;
      tertiary = "#a9c8ff";
      on_tertiary = navy;
      error = red;
      on_error = desktop;
      surface = black;
      on_surface = cream;
      surface_container = raised;
      on_surface_variant = muted;
      outline_variant = line;
      inherit hover;
      on_hover = cream;
      terminal = {
        background = desktop;
        foreground = cream;
        cursor = blue;
        cursor_text = desktop;
        selection_bg = selection;
        selection_fg = cream;
        normal = {
          black = hover;
          inherit
            red
            green
            yellow
            blue
            magenta
            cyan
            ;
          white = "#d9d0bd";
        };
        bright = {
          black = faint;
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
