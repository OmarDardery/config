# VSCodium with Claude Code, Antigravity and automatic shell.nix loading.
{ pkgs, ... }:
let
  pinned = import ../pkgs/vscode-extensions.nix { inherit pkgs; };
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
        };
      extensions = [
        pinned.claude-code
        pinned.antigravity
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
