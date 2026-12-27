# Everything around the desktop: login screen, sound, portals, passwords.
{
  inputs,
  look,
  pkgs,
  ...
}:
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager = {
    defaultSession = "umbriel";
    noctalia-greeter = {
      enable = true;
      # Lets the desktop hand its colors to the login screen without a password.
      passwordless-sync-users = [ "oad" ];
      settings = {
        session.default = "umbriel";
        user.default = "oad";
        appearance = {
          hide_logo = true;
          scheme_selector_position = "hidden";
          power_buttons_position = "bottom-right";
          password_style = "default";
          font_family = look.font;
          wallpaper = {
            blur = 0.0;
            tint = 0.0;
            fill_color = look.desktop;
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
        keyboard = {
          layout = "us,ara";
          options = "grp:alt_shift_toggle";
        };
        cursor = {
          theme = "Bibata-Modern-Ice";
          size = 24;
          path = pkgs.bibata-cursors;
        };
      };
    };
  };

  # Logging in also unlocks saved passwords and SSH keys.
  security.pam.services.greetd.enableGnomeKeyring = true;
  services.gnome = {
    gnome-keyring.enable = true;
    gcr-ssh-agent.enable = true;
    at-spi2-core.enable = true;
  };
  programs.ssh.askPassword = "${pkgs.seahorse}/libexec/seahorse/ssh-askpass";
  xdg.portal.config.umbriel."org.freedesktop.impl.portal.Secret" = "gnome-keyring";
  security.polkit.enable = true;

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true; # Steam
  };
  # Play and pause from headphones.
  hm.services.mpris-proxy.enable = true;

  # The power button locks (see umbriel.nix); closing the lid sleeps, except when
  # a second screen is connected.
  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    HandlePowerKeyLongPress = "ignore";
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
  };
}
