{
  config,
  lib,
  pkgs,
  profile,
  isLaptop,
  ...
}:
let
  epicGamesLauncher = pkgs.callPackage ../pkgs/epic-games-launcher.nix { };
in
{
  options.workstation.gaming.enable = lib.mkEnableOption "Steam, Epic Games Launcher and GameMode";

  config = lib.mkIf config.workstation.gaming.enable {
    programs.steam = {
      enable = true;
      package = pkgs.steam.override {
        extraEnv = lib.optionalAttrs isLaptop {
          STEAM_FORCE_DESKTOPUI_SCALING = toString (import ../lib/display.nix).laptopScale;
        };
      };
    };
    programs.gamemode.enable = true;
    environment.systemPackages = [ epicGamesLauncher ];
    services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];
    users.users.${profile.username}.extraGroups = [ "gamemode" ];
  };
}
