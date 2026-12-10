# Hardware, storage and network diagnostics, plus Wireshark capture.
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
    diagnostics.enable = lib.mkEnableOption "host hardware, storage and network diagnostics";
    wireshark.enable = lib.mkEnableOption "Wireshark with network capture permissions";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.diagnostics.enable {
      programs.mtr.enable = true;
      environment.systemPackages = with pkgs; [
        lshw
        usbutils
        pciutils
        lsof
        strace
        sysstat
        smartmontools
        nvme-cli
        dnsutils
        iperf3
        ethtool
        iw
        wavemon
      ];
    })

    # Unprivileged capture for the wireshark group; USB capture (usbmon) stays off.
    (lib.mkIf cfg.wireshark.enable {
      programs.wireshark = {
        enable = true;
        # Qt GUI; the module's default is the CLI-only build.
        package = pkgs.wireshark;
        # setcap wrapper for dumpcap (cap_net_raw,cap_net_admin), group-restricted.
        dumpcap.enable = true;
      };
      users.users.${profile.username}.extraGroups = [ "wireshark" ];
    })
  ];
}
