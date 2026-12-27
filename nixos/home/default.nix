{
  inputs,
  profile,
  ...
}:
{
  imports = [
    ./shell.nix
    ./git.nix
    ./nix-tools.nix
    inputs.noctalia.homeModules.default
    inputs.umbriel.homeModules.default
    inputs.luciole.homeModules.default
    inputs.zen-browser.homeModules.beta
    ./desktop.nix
    ./files.nix
    ./luciole.nix
    ./noctalia.nix
    ./tablet.nix
    ./umbriel.nix
    ./vscodium.nix
    ./kitty.nix
    ./zen.nix
  ];
  home.username = profile.username;
  home.homeDirectory = profile.homeDirectory;
  home.stateVersion = profile.homeStateVersion;
  programs.man.enable = false;
  manual.manpages.enable = false;
  xdg.mime.enable = false;
}
