# Noctalia: declared settings, palette, app templates and pinned plugins.
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  palette = import ./palette.nix;
  settings = import ./noctalia-settings.nix;
  theme = "${config.xdg.stateHome}/noctalia/theme";
  # Umbriel starts the shell through this. A wallpaper picked in Noctalia is saved
  # in its state file and hides the declared one for good.
  start = pkgs.writeShellApplication {
    name = "noctalia-start";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
    ];
    text = ''
      state=${lib.escapeShellArg "${config.xdg.stateHome}/noctalia"}
      declared=${lib.escapeShellArg settings.wallpaper.default.path}
    ''
    + builtins.readFile ../scripts/wallpaper-reset.sh
    + ''
      exec noctalia
    '';
  };
in
{
  programs.noctalia = {
    enable = true;
    package = null;
    checkConfig = false; # CI validates using the pinned Noctalia executable.
    customPalettes.${palette.name} = palette.noctalia;
    settings = lib.recursiveUpdate settings {
      # One read-only source from the Nix store replaces the online ones.
      plugins.source = [
        {
          name = "pinned";
          kind = "path";
          location = "${import ../pkgs/noctalia-plugins.nix { inherit pkgs; }}";
          enabled = true;
        }
      ];
      theme = {
        mode = "dark";
        source = "custom";
        custom_palette = palette.name;
        templates = {
          # Qt follows the KDE color scheme.
          builtin_ids = [
            "gtk3"
            "gtk4"
            "kcolorscheme"
            "btop"
            "luciole"
          ];
          community_ids = [ ];
          # The built-in Kitty and Umbriel templates edit those apps' config
          # files, which Home Manager owns; these write a file they include.
          user = {
            kitty = {
              input_path = "${inputs.noctalia}/assets/templates/kitty/kitty.conf";
              output_path = "${theme}/kitty.conf";
              post_hook = "pkill -USR1 -x kitty || true";
            };
            umbriel = {
              input_path = "${inputs.noctalia}/assets/templates/umbriel/umbriel.toml";
              output_path = "${theme}/umbriel.toml";
            };
            # Noctalia's community template, pinned; vscodium.nix loads the result.
            vscodium = {
              input_path = "${pkgs.fetchurl {
                url = "https://raw.githubusercontent.com/noctalia-dev/community-templates/9ba06f18ec859a301fd27d96e52333ccd01101eb/vscode/vscode.json";
                hash = "sha256-+ttwrR5teOo4vIth6oumaC/zbCI8xWCYN7uilzAebC8=";
              }}";
              output_path = "${theme}/vscodium.json";
            };
          };
        };
      };
    };
  };
  programs.umbriel.settings.general.autostart = [ (lib.getExe start) ];
  # For the wallpaper picker, if you ever want a picture again.
  xdg.dataFile."noctalia/wallpaper-samples".source = ../assets/wallpapers;
}
