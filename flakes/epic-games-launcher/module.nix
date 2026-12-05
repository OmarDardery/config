{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.epic-games-launcher;
in
{
  options.programs.epic-games-launcher = {
    enable = lib.mkEnableOption "the official Epic Games Launcher (AppImage)";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./package.nix { inherit (cfg) extraEnv; };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { inherit (cfg) extraEnv; }";
      description = "The wrapped launcher.";
    };

    extraEnv = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        PROTON_ENABLE_WAYLAND = "1";
      };
      description = "Environment for the launcher and the games it starts.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    hardware.graphics.enable = lib.mkDefault true;
    # Epic's Easy Anti-Cheat service installer elevates through pkexec.
    security.polkit.enable = lib.mkDefault true;
  };
}
