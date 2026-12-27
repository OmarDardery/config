# CAD, 3D printing and USB access to ESP32 boards.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.workstation.engineering.enable = lib.mkEnableOption "FreeCAD, OrcaSlicer and ESP32 USB access";

  config = lib.mkIf config.workstation.engineering.enable {
    environment.systemPackages = [ pkgs.freecad ];
    services.flatpak.packages = [ "com.orcaslicer.OrcaSlicer" ];
    # Only the udev rules (serial adapters and Espressif's USB port); PlatformIO
    # itself is not installed.
    services.udev.packages = [ pkgs.platformio-core.udev ];
  };
}
