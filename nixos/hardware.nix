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
      # Pinned to 620.85.02 so userspace matches CachyOS's prebuilt signed
      # linux-cachyos-eac-nvidia-open module as well as the latest CachyOS kernel.
      # Build the system before changing this kernel/driver pair.
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
        version = "620.85.02";
        sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
        sha256_aarch64 = "sha256-h30YwEDEoCJG7wpY3zQ9xgajWTrbn8NCvEnm/Tb4vfI=";
        openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
        settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
        persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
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
