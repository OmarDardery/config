# Speed and refresh rate by themselves:
#   charger  balanced     165 Hz
#   battery  power saver   60 Hz
#   game     performance  165 Hz
{
  config,
  lib,
  look,
  pkgs,
  ...
}:
let
  power-policy = lib.getExe (
    pkgs.writeShellApplication {
      name = "power-policy";
      runtimeInputs = [
        config.programs.umbriel.package
        config.services.power-profiles-daemon.package
        pkgs.jq
        pkgs.systemd
        pkgs.wlr-randr
      ];
      runtimeEnv = {
        MODEL = look.screen.model;
        FAST = look.screen.refresh;
        SLOW = look.screen.refreshOnBattery;
      };
      text = builtins.readFile ./power-policy.sh;
    }
  );
in
{
  services.power-profiles-daemon.enable = true;

  systemd.user.services.power-policy = {
    description = "Speed and refresh rate follow the charger and games";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${power-policy} watch";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  programs.gamemode.settings.custom = {
    start = "${power-policy} game-start";
    end = "${power-policy} game-end";
  };
}
