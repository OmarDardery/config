{
  config,
  lib,
  pkgs,
  profile,
  isLaptop,
  ...
}:
let
  # Legendary (Heroic's Epic backend) fixes, until upstream handles them:
  # - A single app's failing Epic API call (e.g. HTTP 503 on Fortnite's manifest)
  #   aborts the whole library refresh, so Heroic shows "Cannot get game info"
  #   for every game. Log a warning and continue instead.
  # - `info` raises KeyError when Epic's catalog entry lacks creationDate.
  legendary = pkgs.legendary-gl.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../pkgs/legendary-tolerate-api-errors.patch ];
    postPatch = (old.postPatch or "") + ''
      substituteInPlace legendary/cli.py --replace-fail \
        'game.metadata["creationDate"]' 'game.metadata.get("creationDate")'
    '';
  });
  heroic = pkgs.heroic.override {
    heroic-unwrapped = pkgs.heroic-unwrapped.override { legendary-gl = legendary; };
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
