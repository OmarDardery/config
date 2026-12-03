# Everything bound to this specific laptop: GPUs, peripherals, extra disks.
{
  config,
  lib,
  ...
}:
{
  boot = {
    # Hardware-autonomous AMD P-State EPP (paired with power-profiles-daemon)
    # and no periodic NMI watchdog interrupts waking idle cores.
    kernelParams = [
      "amd_pstate=active"
      "nmi_watchdog=0"
    ];
    # Power down the idle HDA audio codec/controller when silent (~0.5-1.5 W saved).
    extraModprobeConfig = ''
      options snd_hda_intel power_save=1 power_save_controller=Y
    '';
  };

  hardware = {
    cpu.amd.updateMicrocode = lib.mkDefault true;

    bluetooth = {
      enable = true;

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
      # Pinned to 620.73.04 so userspace matches CachyOS's prebuilt signed
      # linux-cachyos-eac-nvidia-open module as well as the latest CachyOS kernel.
      # Build the system before changing this kernel/driver pair.
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
        version = "620.73.04";
        sha256_64bit = "sha256-tfLi1dqENbMlOTBAFbib9+si/grsjNaQW3puip+bjxs=";
        sha256_aarch64 = "sha256-45QZFS3Hs9hN4tKRrfmripADVpZQqksB7pAEZaS+XkA=";
        openSha256 = "sha256-+GPU2bXC/QWZTt0eH3dTvI0bMAta1GCdU2WFI4E4LWE=";
        settingsSha256 = "sha256-Wrv0F7Eo9X/0Xv5DclI9aIe3FcRtbu9okQJuWBjL8es=";
        persistencedSha256 = "sha256-QOndl1q7veD5aB6AfEe0/K2QHR8+ftLsei/aQrUCN3Q=";
      };
      # Enable modesetting for Wayland and PRIME offload.
      modesetting.enable = true;

      # Use open kernel modules for this Ada GPU.
      open = true;

      nvidiaSettings = false;

      # Preserve the working suspend policy; test resume before enabling.
      powerManagement.enable = false;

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

  # Enforce the 80% battery charge cap and enable kernel-managed PCI runtime PM
  # so idle PCIe controllers allow deep AMD package sleep states.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", ATTR{type}=="Battery", TEST=="charge_control_end_threshold", ATTR{charge_control_end_threshold}="80"
    ACTION=="add", SUBSYSTEM=="pci", TEST=="power/control", ATTR{power/control}="auto"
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
