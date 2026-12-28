{
  networking = {
    networkmanager = {
      enable = true;
      wifi.powersave = false; # it costs ping in games
    };
    nftables.enable = true;
  };
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSSEC = "false";
      LLMNR = "false";
      MulticastDNS = "false";
    };
  };
  # The desktop does not wait for the network.
  systemd.services.NetworkManager-wait-online.enable = false;

  services.tailscale = {
    enable = true;
    openFirewall = true;
    extraSetFlags = [ "--operator=oad" ];
  };
  systemd.services.tailscaled.serviceConfig.Environment = [ "TS_DEBUG_FIREWALL_MODE=nftables" ];
}
