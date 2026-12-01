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
      # Version/hashes from NixOS/nixpkgs@a73abadb83fd64aee8abce72cc56811a178c1905.
      # Build the system before changing this kernel/driver pair.
      package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
        version = "615.78.08";
        sha256_64bit = "sha256-Pj9t3cLudnoIGFMAr3vjyyhuznZpjS3eNSRZl4LQf/4=";
        sha256_aarch64 = "sha256-UHYBE1AYHoGgMfD9AS/jX+S+N8eCDWUft6qolK9Eejc=";
        openSha256 = "sha256-HBINiOjL0ZJLIAJeNIBYHBnwgUXtNwPPtnFpAI1YwF4=";
        settingsSha256 = "sha256-inDRpG02sdDgHmlqgu/DsgK8OFdOt1fZIYyXdhlGC/c=";
        persistencedSha256 = "sha256-RzeR6Ldct6MUxjnXRyThdh5Y3jjMehTVg85MtwuWNX4=";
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
