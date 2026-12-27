# Applies the weekly, CI-tested flake.lock update in the background.
{
  config,
  lib,
  pkgs,
  profile,
  ...
}:
let
  # Generated on this machine and kept out of Git; the service adds them to its
  # own copy of main.
  localFiles = lib.filterAttrs (_: builtins.pathExists) {
    "hardware-configuration.nix" = ../hardware-configuration.nix;
    "local-profile.nix" = ../local-profile.nix;
    "local-system.json" = ../local-system.json;
  };
  catch-up = pkgs.writeShellApplication {
    name = "config-catch-up";
    runtimeInputs = [
      config.nix.package
      pkgs.coreutils
      pkgs.findutils
      pkgs.gitMinimal
      pkgs.gnutar
      pkgs.libnotify
      pkgs.procps
      pkgs.util-linux
    ];
    text = builtins.readFile ../scripts/config-catch-up.sh;
  };
in
{
  options.workstation.catchUp.enable = lib.mkEnableOption "the weekly background update";

  config = lib.mkIf config.workstation.catchUp.enable {
    environment.etc = lib.mapAttrs' (
      name: source: lib.nameValuePair "config-catch-up/${name}" { inherit source; }
    ) localFiles;

    systemd.services.config-catch-up = {
      description = "Apply the weekly configuration update";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      unitConfig.ConditionACPower = true;
      # A rebuild must not stop the service that is running it.
      restartIfChanged = false;
      unitConfig.X-StopOnRemoval = false;
      environment = {
        HOME = "/root";
        CATCH_UP_USER = profile.username;
        CATCH_UP_CHECKOUT = profile.configRepo;
        CATCH_UP_URL = "https://github.com/OmarDardery/config.git";
        CATCH_UP_HOST = profile.hostName;
        CATCH_UP_EAC = lib.boolToString config.workstation.eac.enable;
      };
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe catch-up;
        StateDirectory = "config-catch-up";
        StateDirectoryMode = "0700";
        TimeoutStartSec = "4h";
        Nice = 19;
        CPUSchedulingPolicy = "idle";
        IOSchedulingClass = "idle";
      };
    };
    # Usually one small request to GitHub, and nothing at all on battery.
    systemd.timers.config-catch-up = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* 00/2:20";
        RandomizedDelaySec = "10min";
        AccuracySec = "5min";
      };
    };
  };
}
