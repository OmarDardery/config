{
  config,
  lib,
  pkgs,
  inputs,
  profile,
  isLaptop,
  ...
}:
{
  # Official Epic Games Launcher from Epic's AppImage (flakes/epic-games-launcher).
  imports = [ inputs.epic-games-launcher.nixosModules.default ];

  options.workstation.gaming.enable = lib.mkEnableOption "Steam, the Epic Games Launcher and GameMode";

  config = lib.mkIf config.workstation.gaming.enable {
    programs.steam = {
      enable = true;
      package = pkgs.steam.override {
        extraEnv = lib.optionalAttrs isLaptop {
          STEAM_FORCE_DESKTOPUI_SCALING = toString (import ../lib/display.nix).laptopScale;
        };
      };
    };
    programs.gamemode = {
      enable = true;
      settings.general = {
        # Raise game priority and let GameMode grant SCHED_ISO when it helps.
        renice = 10;
        softrealtime = "auto";
        inhibit_screensaver = 1;
      };
    };
    programs.epic-games-launcher = {
      enable = true;
      extraEnv = {
        # XWayland stays disabled on Umbriel, so GE-Proton uses native Wayland.
        PROTON_ENABLE_WAYLAND = "1";
      }
      // lib.optionalAttrs isLaptop {
        # Render D3D11 (DXVK) and D3D12 (VKD3D-Proton) games on the NVIDIA dGPU,
        # while the launcher's own WebKit UI stays on the AMD iGPU.
        DXVK_FILTER_DEVICE_NAME = "NVIDIA";
        VKD3D_FILTER_DEVICE_NAME = "NVIDIA";
      };
    };
    services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];
    users.users.${profile.username}.extraGroups = [ "gamemode" ];
  };
}
