{ pkgs, inputs, ... }:
{
  environment.systemPackages =
    (import ../../../non-nixos/packages.nix { inherit pkgs; }).desktop
    ++ (with pkgs; [
      inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
      # nixpkgs build (MPL-2.0), served from cache.nixos.org; launch: brave-origin.
      brave-origin
      imagemagick
      ffmpegthumbnailer
      satty
      hyprpicker
      (writeShellApplication {
        name = "screenshot-desktop";
        runtimeInputs = with pkgs; [ grim slurp satty wl-clipboard coreutils ];
        text = builtins.readFile ../../scripts/screenshot.sh;
      })
      gnome-disk-utility
      seahorse
      sshfs
      glib
      curl
      jq
      file
      rsync
      zip
      unzip
      _7zz
    ]);

  environment.sessionVariables = {
    BROWSER = "brave-origin";
    TERMINAL = "kitty";
    # GTK3 preserves output selection for Impress presentations over HDMI.
    SAL_USE_VCLPLUGIN = "gtk3";
  };
  qt = {
    enable = true;
    platformTheme = "kde";
    style = "breeze";
  };
  programs.ssh.askPassword = "${pkgs.seahorse}/libexec/seahorse/ssh-askpass";
}
