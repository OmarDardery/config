# Stands in for the laptop's own file when testing. Not a real disk: never use it.
{
  nixpkgs.hostPlatform = "x86_64-linux";
  fileSystems."/" = {
    device = "none";
    fsType = "tmpfs";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/TEST-ONLY";
    fsType = "vfat";
  };
}
