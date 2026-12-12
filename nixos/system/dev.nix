# Docker, VirtualBox, plus FreeCAD, PlatformIO and OrcaSlicer.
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
    virtualbox.enable = lib.mkEnableOption "Oracle VirtualBox";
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

    # KVM backend: no out-of-tree vboxdrv, so VMs also run on the signed EAC
    # kernel (module.sig_enforce=1). Matches the cached nixpkgs virtualboxKvm.
    (lib.mkIf cfg.virtualbox.enable {
      users.users.${profile.username}.extraGroups = [ "vboxusers" ];
      virtualisation.virtualbox.host = {
        enable = true;
        enableKvm = true;
        # Host-only vboxnet0 needs vboxnetadp; VMs use NAT.
        addNetworkInterface = false;
        # Hardening guards vboxdrv device files, which the KVM backend does not use.
        enableHardening = false;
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
