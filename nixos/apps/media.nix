# Watching, listening, pictures, and talking to people.
{ pkgs, ... }:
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
}
