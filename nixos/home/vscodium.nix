# VSCodium with Claude Code, Antigravity and automatic shell.nix loading.
{ pkgs, config, ... }:
let
  pinned = import ../pkgs/vscode-extensions.nix { inherit pkgs; };
  # Colors follow the shared palette; Noctalia writes the theme file.
  theme = import ../pkgs/noctalia-vscode-theme.nix {
    inherit pkgs;
    themeFile = "${config.xdg.stateHome}/noctalia/theme/vscodium.json";
  };
in
{
  programs.vscodium = {
    enable = true;
    profiles.default = {
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;
      # Settings below are merged in; anything changed in the app is kept.
      mutableUserSettings = true;
      userSettings =
        builtins.fromJSON (builtins.readFile ../../non-nixos/dotfiles/VSCodium/User/settings.json)
        // {
          "editor.fontFamily" = "'JetBrainsMono Nerd Font', monospace";
          "terminal.integrated.defaultProfile.linux" = "zsh";
          "window.autoDetectColorScheme" = false;
          "workbench.colorTheme" = "Noctalia";
        };
      extensions = [
        pinned.claude-code
        pinned.antigravity
        theme
        # Opens a project with the tools from its shell.nix.
        pkgs.vscode-extensions.mkhl.direnv
      ];
    };
  };
  # Keep the downloaded archives, or a cleanup would fetch 180 MB again the next
  # time a Nixpkgs update repacks the extensions.
  home.extraDependencies = [
    pinned.claude-code.src
    pinned.antigravity.src
  ];
}
