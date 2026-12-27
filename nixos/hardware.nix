# Everything bound to this specific laptop: GPUs, peripherals, extra disks.
{
  config,
  lib,
  pkgs,
  profile,
  ...
}:
{
  users.groups.battery_ctl = { };
  users.users.${profile.username}.extraGroups = [ "battery_ctl" ];

  boot = {
    # Hardware-autonomous AMD P-State EPP (paired with power-profiles-daemon)
    # and no periodic NMI watchdog interrupts waking idle cores.
    kernelParams = [
      "amd_pstate=active"
      "nmi_watchdog=0"
    ];
    # Power down the idle HDA audio codec/controller when silent (~0.5-1.5 W saved).
    # Wi-Fi: disable PCIe ASPM / firmware power save on the MediaTek and
    # Realtek cards these laptops ship with; both cause latency spikes and
    # beacon loss under load. Options for absent drivers are ignored.
    extraModprobeConfig = ''
      options snd_hda_intel power_save=1 power_save_controller=Y
      options mt7921e disable_aspm=1
      options mt7925e disable_aspm=1
      options rtw89_pci disable_aspm_l1=1 disable_aspm_l1ss=1
      options rtw89_core disable_ps_mode=1
    '';
  };

  hardware = {
    cpu.amd.updateMicrocode = lib.mkDefault true;

    bluetooth = {
      enable = true;
      # Stay off until turned on from the control centre; saves idle power.
      powerOnBoot = false;

      # Enable battery reporting for Bluetooth peripherals.
      settings.General.Experimental = true;
    };

    # Xbox Bluetooth controller support; USB uses the kernel xpad driver.
    xpadneo.enable = true;

    # Native tablet driver. Configure pen mappings through its own UI.
    uinput.enable = true;
    opentabletdriver.enable = true;

    # NVIDIA driver and PRIME offload policy.
    nvidia = {
      # Always CachyOS's tested kernel/driver pair: the userspace version and
      # hashes come from pkgs/cachyos-eac.json (refreshed by `nix run .#eac-update`),
      # matching the signed linux-cachyos-eac-nvidia-open module. The normal
      # CachyOS kernel builds the same release's open module from source.
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver pkgs.cachyosEac.nvidiaDriverArgs;
      # Enable modesetting for Wayland and PRIME offload.
      modesetting.enable = true;

      # Use open kernel modules for this Ada GPU.
      open = true;

      nvidiaSettings = false;

      # Power the dGPU off (D3cold) whenever no application uses it. Without
      # this, NixOS installs no runtime-PM rules and the card idles at 5-10 W.
      powerManagement.finegrained = true;

      # The AMD iGPU drives the desktop; NVIDIA is used through nvidia-offload.
      # Bus IDs use decimal PCI addresses.
      prime = {
        nvidiaBusId = "PCI:1:0:0";
        amdgpuBusId = "PCI:102:0:0";

        offload = {
          enable = true;
          enableOffloadCmd = true;
        };
      };
    };
  };

  # Start every boot with an 80% battery charge cap; the bar's battery menu can
  # change it until the next one. Its group may write only the two limits.
  # Enable kernel-managed PCI runtime PM
  # so idle PCIe controllers allow deep AMD package sleep states. Network
  # controllers (PCI class 0x02xxxx) stay powered: runtime suspend on the Wi-Fi
  # card causes packet loss and ping spikes.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", TEST=="charge_control_end_threshold", TEST!="/run/battery-cap-set", ATTR{charge_control_end_threshold}="80", RUN+="${pkgs.coreutils}/bin/touch /run/battery-cap-set"
    ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT*", TEST=="charge_control_end_threshold", RUN+="${pkgs.coreutils}/bin/chgrp battery_ctl /sys$devpath/charge_control_end_threshold", RUN+="${pkgs.coreutils}/bin/chmod 0664 /sys$devpath/charge_control_end_threshold"
    ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT*", TEST=="charge_control_start_threshold", RUN+="${pkgs.coreutils}/bin/chgrp battery_ctl /sys$devpath/charge_control_start_threshold", RUN+="${pkgs.coreutils}/bin/chmod 0664 /sys$devpath/charge_control_start_threshold"
    ACTION=="add", SUBSYSTEM=="pci", ATTR{class}!="0x02*", TEST=="power/control", ATTR{power/control}="auto"
    ACTION=="add", SUBSYSTEM=="pci", ATTR{class}=="0x02*", TEST=="power/control", ATTR{power/control}="on"
  '';

  # Keep the iGPU first in the PRIME driver list.
  services.xserver.videoDrivers = [
    "amdgpu"
    "nvidia"
  ];

  environment.sessionVariables = {
    # Work around AMD stripe corruption in both desktop and greeter; relog to change.
    AMD_DEBUG = "nodcc";
    # Keep VA-API hardware video decode on the AMD VCN engine so video playback
    # never wakes the NVIDIA dGPU out of D3cold.
    LIBVA_DRIVER_NAME = "radeonsi";
  };
}
