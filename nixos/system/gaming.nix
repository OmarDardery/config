{
  config,
  lib,
  pkgs,
  profile,
  isLaptop,
  ...
}:
{
  options.workstation.gaming.enable = lib.mkEnableOption "Steam, Heroic and GameMode";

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
    # Heroic for Epic, GOG and Amazon games (Fortnite included).
    environment.systemPackages = [
      (pkgs.heroic.override {
        extraEnv = {
          # XWayland stays disabled on Umbriel, so Proton uses native Wayland.
          PROTON_ENABLE_WAYLAND = "1";
        }
        // lib.optionalAttrs isLaptop {
          # Render D3D11 (DXVK) and D3D12 (VKD3D-Proton) games on the NVIDIA dGPU,
          # while Heroic's own UI stays on the AMD iGPU.
          DXVK_FILTER_DEVICE_NAME = "NVIDIA";
          VKD3D_FILTER_DEVICE_NAME = "NVIDIA";
        };
      })
    ];
    # The Easy Anti-Cheat service installer elevates through pkexec.
    security.polkit.enable = true;
    services.flatpak.packages = [ "com.vysp3r.ProtonPlus" ];
    users.users.${profile.username}.extraGroups = [ "gamemode" ];
  };
}
