{
  config,
  lib,
  pkgs,
  inputs,
  profile,
  isLaptop,
  ...
}:
let
  # See the nixpkgs-heroic input in flake.nix: keep the last Heroic/Legendary
  # pair that loaded the Epic library. Drop this once 26.11's Heroic works.
  heroicPkgs = import inputs.nixpkgs-heroic {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = import ../package-policy.nix;
  };
  heroic = heroicPkgs.heroic.override {
    extraPkgs =
      p: with p; [
        python3
        systemd
      ];
    # XWayland stays disabled on Umbriel, so default Proton/GE-Proton to native Wayland.
    extraEnv = {
      PROTON_ENABLE_WAYLAND = "1";
    };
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
    programs.gamemode = {
      enable = true;
      settings.general = {
        # Raise game priority and let GameMode grant SCHED_ISO when it helps.
        renice = 10;
        softrealtime = "auto";
        inhibit_screensaver = 1;
      };
    };
    environment.systemPackages = [ heroic ];
    services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];
    users.users.${profile.username}.extraGroups = [ "gamemode" ];
  };
}
