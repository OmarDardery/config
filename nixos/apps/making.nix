# CAD, 3D printing and ESP32 boards.
{ pkgs, ... }:
{
  environment.systemPackages = [ pkgs.freecad ];
  services.flatpak.packages = [ "com.orcaslicer.OrcaSlicer" ];

  # Lets projects flash boards over USB. PlatformIO itself belongs in a shell.nix.
  services.udev.packages = [ pkgs.platformio-core.udev ];
  users.users.oad.extraGroups = [ "dialout" ];
}
