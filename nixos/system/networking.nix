{ profile, ... }:
{
  networking.hostName = profile.hostName;
  networking.networkmanager = {
    enable = true;
    wifi.powersave = true;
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
}
