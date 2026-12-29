# The phone: KDE Connect, over Tailscale only, and its panel in the bar.
{
  config,
  inputs,
  pkgs,
  ...
}:
let
  tailscale = config.services.tailscale.interfaceName;
  ports = [
    {
      from = 1714;
      to = 1764;
    }
  ];
  # From Noctalia's community plugins; new versions come with `up`.
  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  plugins = pkgs.runCommand "noctalia-plugins" { } ''
    mkdir $out
    cp -r ${inputs.noctalia-plugins}/phone-connect $out/
    chmod -R u+w $out
    substituteInPlace $out/phone-connect/messaging-service.luau \
      --replace-fail '"python3"' '"${python}/bin/python3"' \
      --replace-fail 'exec python3' 'exec ${python}/bin/python3'
  '';
in
{
  programs.kdeconnect = {
    enable = true;
    openFirewall = false; # would open the ports on every network
  };
  hm.services.kdeconnect.enable = true;
  networking.firewall.interfaces.${tailscale} = {
    allowedTCPPortRanges = ports;
    allowedUDPPortRanges = ports;
  };
  # It also calls phones on the Wi-Fi itself, so the way out is closed too.
  networking.nftables.tables.phone = {
    family = "inet";
    content = ''
      chain output {
        type filter hook output priority filter;
        oifname != { "lo", "${tailscale}" } meta l4proto { tcp, udp } th dport 1714-1764 reject
      }
    '';
  };

  # What the panel runs: gdbus, a file picker, and the phone's files as a folder.
  environment.systemPackages = with pkgs; [
    glib
    kdePackages.kdialog
    sshfs
  ];
  hm.programs.noctalia.settings = {
    plugins = {
      auto_update = "none";
      enabled = [ "icefish/phone-connect" ];
      source = [
        {
          name = "nix";
          kind = "path";
          location = "${plugins}";
        }
      ];
    };
    plugin_settings."icefish/phone-connect" = {
      panel_placement = "widget";
      battery_display = "percent";
    };
  };
}
