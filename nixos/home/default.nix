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
    ../../non-nixos/home/editors
    inputs.noctalia.homeModules.default
    inputs.umbriel.homeModules.default
    inputs.luciole.homeModules.default
    ./desktop.nix
    ./files.nix
    ./luciole.nix
    ./noctalia.nix
    ./tablet.nix
    ./umbriel.nix
    ./kitty.nix
  ];
  home.username = profile.username;
  home.homeDirectory = profile.homeDirectory;
  home.stateVersion = profile.homeStateVersion;
  programs.home-manager.enable = false;
  programs.man.enable = false;
  manual.manpages.enable = false;
  xdg.mime.enable = false;
}
