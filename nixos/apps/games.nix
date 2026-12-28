# Steam, Heroic (Epic, GOG, Amazon) and ProtonPlus. Fortnite also needs ../eac.
{ look, pkgs, ... }:
{
  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      extraEnv.STEAM_FORCE_DESKTOPUI_SCALING = toString look.screen.scale;
    };
  };

  environment.systemPackages = [
    (pkgs.heroic.override {
      extraEnv = {
        # Games draw on Wayland directly instead of through XWayland.
        PROTON_ENABLE_WAYLAND = "1";
        # Games run on the NVIDIA card, Heroic itself on the AMD one.
        DXVK_FILTER_DEVICE_NAME = "NVIDIA";
        VKD3D_FILTER_DEVICE_NAME = "NVIDIA";
      };
    })
  ];
  services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];

  # Games started with `gamemoderun` get full speed; see ../system/power.nix.
  programs.gamemode = {
    enable = true;
    settings.general = {
      renice = 10;
      softrealtime = "auto";
      inhibit_screensaver = 1;
    };
  };
  users.users.oad.extraGroups = [ "gamemode" ];
}
