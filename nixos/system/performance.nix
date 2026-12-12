# CachyOS kernel via its own pinned flake overlay and binary cache.
{ inputs, pkgs, ... }:
{
  # The pinned overlay matches upstream's kernel build environment.
  # Do not make the CachyOS flake input follow this system's nixpkgs.
  nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
  boot.kernelModules = [ "tcp_bbr" ];

  services.power-profiles-daemon.enable = true;

  # sched-ext scheduler from the CachyOS kernel: LAVD favours latency-critical
  # tasks (games, the compositor) and --autopower follows the power profile.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = "Auto";
      scheds.scx_lavd.auto_mode = [ "--autopower" ];
    };
  };
  services.fstrim.enable = true;

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  # Recover gracefully from runaway memory pressure on 14 GiB RAM instead of freezing.
  systemd.oomd = {
    enable = true;
    enableRootSlice = true;
    enableSystemSlice = true;
    enableUserSlices = true;
  };

  # Bypass software I/O scheduling on NVMe drives; keep low latency on SATA/USB SSDs.
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]n[0-9]", ATTR{queue/scheduler}="none"
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="mq-deadline"
  '';

  # Tune VM reclaim for zram, smooth writeback for battery/responsiveness,
  # disable periodic NMI watchdog wakeups, and enable BBR+FQ congestion control.
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.dirty_ratio" = 10;
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.vfs_cache_pressure" = 50;
    "kernel.nmi_watchdog" = 0;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.tcp_fastopen" = 3;
  };
}
