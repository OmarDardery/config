# Docker, plus FreeCAD, PlatformIO and OrcaSlicer.
{
  config,
  lib,
  pkgs,
  profile,
  ...
}:
let
  cfg = config.workstation;
in
{
  options.workstation = {
    containers.enable = lib.mkEnableOption "Docker container runtime";
    engineering.enable = lib.mkEnableOption "FreeCAD, PlatformIO and OrcaSlicer";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.containers.enable {
      users.users.${profile.username}.extraGroups = [ "docker" ];
      virtualisation.docker = {
        enable = true;
        # Socket-activated: the daemon starts on first use, not at boot.
        enableOnBoot = false;
        autoPrune = {
          enable = true;
          dates = "weekly";
        };
        daemon.settings.builder.gc = {
          enabled = true;
          defaultKeepStorage = "15GB";
        };
      };
    })

    (lib.mkIf cfg.engineering.enable {
      environment.systemPackages = with pkgs; [
        freecad
        platformio-core
      ];
      services.flatpak.packages = [ "com.orcaslicer.OrcaSlicer" ];
      services.udev.packages = [ pkgs.platformio-core.udev ];
    })
  ];
}
