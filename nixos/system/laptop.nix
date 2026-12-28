# This machine: an ASUS TUF A14 with an AMD chip, an NVIDIA card and an 80% battery limit.
{ config, pkgs, ... }:
{
  hardware = {
    cpu.amd.updateMicrocode = true;
    xpadneo.enable = true; # Xbox controllers over Bluetooth
    bluetooth = {
      enable = true;
      powerOnBoot = false; # turn it on from the bar
      settings.General.Experimental = true; # battery level of headphones
    };

    # The AMD chip draws the desktop. The NVIDIA card is off until a game, or
    # `nvidia-offload <app>`, asks for it.
    nvidia = {
      # The driver that matches the signed kernel in ../eac.
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver pkgs.cachyosEac.nvidiaDriverArgs;
      open = true;
      modesetting.enable = true;
      nvidiaSettings = false;
      powerManagement.finegrained = true;
      prime = {
        amdgpuBusId = "PCI:102:0:0";
        nvidiaBusId = "PCI:1:0:0";
        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
      };
    };
  };
  services.xserver.videoDrivers = [
    "amdgpu"
    "nvidia"
  ];
  environment.sessionVariables = {
    AMD_DEBUG = "nodcc"; # striped windows without this
    LIBVA_DRIVER_NAME = "radeonsi"; # video never wakes the NVIDIA card
  };

  boot.kernelParams = [
    "amd_pstate=active"
    "nmi_watchdog=0"
  ];
  # Sound chip sleeps when silent. Wi-Fi does not: its sleep modes drop packets.
  boot.extraModprobeConfig = ''
    options snd_hda_intel power_save=1 power_save_controller=Y
    options mt7921e disable_aspm=1
    options mt7925e disable_aspm=1
    options rtw89_pci disable_aspm_l1=1 disable_aspm_l1ss=1
    options rtw89_core disable_ps_mode=1
  '';

  # Stop charging at 80%, which keeps the battery healthy; let idle devices sleep,
  # except network cards.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", TEST=="charge_control_end_threshold", ATTR{charge_control_end_threshold}="80"
    ACTION=="add", SUBSYSTEM=="pci", ATTR{class}!="0x02*", TEST=="power/control", ATTR{power/control}="auto"
    ACTION=="add", SUBSYSTEM=="pci", ATTR{class}=="0x02*", TEST=="power/control", ATTR{power/control}="on"
  '';

  services.upower.enable = true;
  services.fwupd.enable = true;
}
