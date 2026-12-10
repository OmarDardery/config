# Wayland session, login greeter, portals and audio; application packages live in apps.nix.
{
  lib,
  pkgs,
  inputs,
  profile,
  ...
}:
{
  imports = [
    inputs.umbriel.nixosModules.default
    inputs.luciole.nixosModules.default
    inputs.noctalia-greeter.nixosModules.default
  ];
  programs.umbriel.enable = true;
  programs.kdeconnect.enable = true;
  # Umbriel supplies its own portal and GTK file chooser.
  xdg.portal = {
    config.umbriel."org.freedesktop.impl.portal.Secret" = "gnome-keyring";
  };

  # No X11: Umbriel is the sole Wayland session and XWayland stays off.
  programs.xwayland.enable = lib.mkForce false;
  services.udisks2.enable = true;
  services.gnome.at-spi2-core.enable = true;
  services.gnome.gcr-ssh-agent.enable = true;

  # greetd unlocks the keyring (see the greeter below).
  services.gnome.gnome-keyring.enable = true;
  services.gvfs.enable = true;
  # Luciole needs GVfs for Trash and remote folders; it renders its own thumbnails.
  # Upstream sets Meson werror=true, which trips GCC 16's false-positive
  # -Werror=maybe-uninitialized inside std::expected/std::shared_ptr.
  programs.luciole = {
    enable = true;
    package = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (prev: {
      mesonFlags = (prev.mesonFlags or [ ]) ++ [ "-Dwerror=false" ];
    });
  };

  services.upower.enable = true;
  services.fwupd.enable = true;

  # Umbriel handles short presses; do not race its lock-screen power controls.
  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    HandlePowerKeyLongPress = "ignore";
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };

  # One desktop audio stack, including PulseAudio and 32-bit Steam/Proton ALSA clients.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
  };

  services.udev.packages = [ pkgs.libmtp.out ];

  # Noctalia Greeter is the single native Wayland login manager.
  services.displayManager = {
    defaultSession = "umbriel";
    noctalia-greeter = {
      enable = true;
      settings = {
        session.default = "umbriel";
        user.default = profile.username;
        # Do not pin a palette or wallpaper: Noctalia's Synced colors and
        # chosen wallpaper should follow the current desktop appearance.
        # macOS-style login: large clock at the top, heavily frosted
        # wallpaper and a bare password field, without logo or scheme picker.
        appearance = {
          hide_logo = true;
          scheme_selector_position = "hidden";
          power_buttons_position = "bottom-right";
          password_style = "default";
          font_family = "Inter";
          wallpaper = {
            # Dark fallback until the first appearance sync has installed
            # the desktop wallpaper.
            blur = 0.75;
            tint = 0.15;
            fill_color = "#11151e";
          };
        };
        clock = {
          enabled = true;
          position = "top-center";
          time_format = "{:%H:%M}";
          date_format = "%A %-d %B";
          time_font_size = 96;
          date_font_size = 18;
        };
        # Same layouts and switch chord as the desktop.
        keyboard = {
          layout = "us,ara";
          options = "grp:alt_shift_toggle";
        };
        cursor = {
          theme = "macOS";
          size = 24;
          path = pkgs.apple-cursor;
        };
      };
      # Only the narrowly scoped appearance-sync action is passwordless.
      passwordless-sync-users = [ profile.username ];
    };
  };

  # greetd authenticates the session and unlocks the GNOME keyring.
  security.pam.services.greetd.enableGnomeKeyring = true;
}
