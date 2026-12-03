{
  config,
  lib,
  profile,
  ...
}:
{
  options.workstation.network.iwd = lib.mkEnableOption ''
    iwd as NetworkManager's Wi-Fi backend instead of wpa_supplicant (fewer
    background scans and faster roaming; try it if ping spikes persist)'';

  config = {
    networking.hostName = profile.hostName;
    networking.networkmanager = {
      enable = true;
      # 802.11 power save parks the radio between beacons, which shows up as
      # periodic ping spikes and packet loss in games (~0.5-1 W cost).
      wifi.powersave = false;
      wifi.backend = lib.mkIf config.workstation.network.iwd "iwd";
    };
    networking.nftables.enable = true;
    # Local DNS stub cache speeds up repeated lookups, works cleanly with Tailscale
    # MagicDNS, and avoids conflicting with Avahi when printing is enabled.
    services.resolved = {
      enable = true;
      settings.Resolve = {
        DNSSEC = "false";
        LLMNR = "false";
        MulticastDNS = "false";
      };
    };
    # Reaching the desktop does not require an online network.
    systemd.services.NetworkManager-wait-online.enable = false;
  };
}
