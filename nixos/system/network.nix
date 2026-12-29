{ config, pkgs, ... }:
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
  # Always on: it reconnects by itself, and a `tailscale down` lasts until the next
  # start or wake. Before you have signed in there is nothing to turn on.
  systemd.services.tailscale-on = {
    after = [ "tailscaled.service" ];
    wantedBy = [
      "tailscaled.service"
      "post-resume.target"
    ];
    path = [
      config.services.tailscale.package
      pkgs.jq
    ];
    serviceConfig.Type = "oneshot";
    script = ''
      for _ in {1..30}; do
        state=$(tailscale status --json | jq -r .BackendState) || state=NoState
        [ "$state" = NoState ] || break
        sleep 1
      done
      if [ "$state" = Stopped ]; then tailscale up; fi
    '';
  };
  systemd.services.tailscaled.serviceConfig.Environment = [ "TS_DEBUG_FIREWALL_MODE=nftables" ];
}
