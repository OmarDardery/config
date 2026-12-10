# Desktop applications, fonts, display tools and Flatpaks.
{
  config,
  lib,
  pkgs,
  inputs,
  isLaptop,
  ...
}:
let
  display = import ../lib/display.nix;
in
{
  imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

  environment.systemPackages =
    (import ../../non-nixos/packages.nix { inherit pkgs; }).desktop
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
        runtimeInputs = with pkgs; [
          grim
          slurp
          satty
          wl-clipboard
          coreutils
        ];
        text = builtins.readFile ../scripts/screenshot.sh;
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
      nwg-displays
      wl-mirror
    ])
    ++ lib.optionals isLaptop [
      (pkgs.writeShellApplication {
        name = "mirror-laptop";
        runtimeInputs = [
          config.programs.umbriel.package
          pkgs.jq
          pkgs.wl-mirror
        ];
        text = ''
          target=''${1:-}
          outputs=$(umbriel outputs --json)
          panel=$(jq -er --arg make ${lib.escapeShellArg display.laptopMake} --arg model ${lib.escapeShellArg display.laptopModel} '
            [.[] | select(.make == $make and .model == $model and .enabled) | .name]
            | if length == 1 then .[0] else error("Expected one active laptop panel") end
          ' <<< "$outputs")
          if [[ -n "$target" ]]; then
            if ! jq -e --arg out "$target" 'any(.[]; .name == $out and .enabled)' <<< "$outputs" >/dev/null; then
              printf '%s is not active; connect and enable it first.\n' "$target" >&2
              exit 1
            fi
          else
            target=$(jq -r --arg panel "$panel" '
              [.[] | select(.enabled and .name != $panel) | .name] as $ext
              | if ($ext | index("HDMI-A-1")) != null then "HDMI-A-1"
                elif ($ext | length) == 1 then $ext[0]
                else empty end
            ' <<< "$outputs")
            if [[ -z "$target" ]]; then
              printf '%s\n' 'No single external output active; connect a display or pass its name (mirror-laptop OUTPUT).' >&2
              exit 1
            fi
          fi
          exec wl-mirror --fullscreen-output "$target" "$panel"
        '';
      })
    ];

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

  fonts = {
    packages = (import ../../non-nixos/packages.nix { inherit pkgs; }).fonts;
    fontDir.enable = true;
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = {
        enable = true;
        style = "slight";
      };
      subpixel.rgba = "rgb";
      defaultFonts = {
        sansSerif = [
          "Inter"
          "Noto Sans"
        ];
        serif = [ "Noto Serif" ];
        monospace = [ "JetBrainsMono Nerd Font" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };

  # Follow the NixOS non-Nix application integration: expose real files at the
  # standard path, rather than store symlinks that some sandboxes cannot follow.
  # https://wiki.nixos.org/wiki/Fixes_for_non-Nix_applications
  fileSystems."/usr/share/fonts" = {
    # A generation-specific source also makes rebuilds replace the mount;
    # bindfs resolves its source at startup and otherwise retains old fonts.
    device = "${config.system.path}/share/X11/fonts";
    fsType = "fuse.bindfs";
    options = [
      "ro"
      "resolve-symlinks"
      "x-gvfs-hide"
    ];
  };

  # Declared Flatpaks install at activation; unmanaged ones are left alone.
  services.flatpak = {
    enable = true;
    packages = [
      "com.discordapp.Discord"
    ];
    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
    ];
    update.onActivation = true;
  };
}
