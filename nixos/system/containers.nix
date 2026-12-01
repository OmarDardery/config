{
  config,
  lib,
  profile,
  ...
}:
{
  options.workstation.containers.enable = lib.mkEnableOption "Docker container runtime";

  config = lib.mkIf config.workstation.containers.enable {
    users.users.${profile.username}.extraGroups = [ "docker" ];

    virtualisation.docker = {
      enable = true;
      enableOnBoot = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
      daemon.settings.builder.gc = {
        enabled = true;
        defaultKeepStorage = "15GB";
      };
    };
  };
}
