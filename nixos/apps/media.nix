# Watching, listening, pictures, and talking to people.
{ config, pkgs, ... }:
let
  # KDE Connect answers over Tailscale only, not on whatever Wi-Fi you are on.
  phone = [
    {
      from = 1714;
      to = 1764;
    }
  ];
in
{
  environment.systemPackages = with pkgs; [
    imv
    gimp
    imagemagick
  ];
  services.flatpak.packages = [ "com.discordapp.Discord" ];

  hm.programs.mpv = {
    enable = true;
    config = {
      vo = "gpu-next";
      hwdec = "auto-safe";
      gpu-context = "wayland";
    };
  };

  programs.kdeconnect.enable = true;
  hm.services.kdeconnect.enable = true;
  networking.firewall.interfaces.${config.services.tailscale.interfaceName} = {
    allowedTCPPortRanges = phone;
    allowedUDPPortRanges = phone;
  };
}
