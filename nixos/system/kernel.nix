# CachyOS's kernel, ready-built, and settings for 14 GB of memory.
{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
  boot.kernelModules = [ "tcp_bbr" ];

  boot.loader = {
    timeout = lib.mkDefault 2;
    systemd-boot.configurationLimit = lib.mkDefault 10; # the boot partition is 1 GB
    systemd-boot.editor = false; # or anyone could start a root shell from the menu
  };
  boot.tmp.cleanOnBoot = true;

  # Compressed swap in memory, and a clean stop for the app that eats it all.
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
  systemd.oomd = {
    enable = true;
    enableRootSlice = true;
    enableSystemSlice = true;
    enableUserSlices = true;
  };
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.vfs_cache_pressure" = 50;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.tcp_fastopen" = 3;
  };
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]n[0-9]", ATTR{queue/scheduler}="none"
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
  '';
  services.fstrim.enable = true;

  services.journald.settings.Journal = {
    SystemMaxUse = "1G";
    MaxRetentionSec = "1month";
  };
  # A stuck service delays shutdown by 15 seconds, not 90.
  systemd.settings.Manager.DefaultTimeoutStopSec = "15s";
}
