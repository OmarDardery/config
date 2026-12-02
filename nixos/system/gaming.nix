{
  config,
  lib,
  pkgs,
  profile,
  isLaptop,
  ...
}:
let
  heroic = pkgs.heroic.override {
    extraPkgs =
      p: with p; [
        python3
        systemd
      ];
    extraProfile = ''
      # XWayland stays disabled on Umbriel, so default Proton/GE-Proton to native Wayland.
      export PROTON_ENABLE_WAYLAND="''${PROTON_ENABLE_WAYLAND:-1}"
    '';
  };
in
{
  options.workstation.gaming.enable = lib.mkEnableOption "Steam, Heroic Games Launcher and GameMode";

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
    environment.systemPackages = [ heroic ];
    services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];
    users.users.${profile.username}.extraGroups = [ "gamemode" ];
  };
}
