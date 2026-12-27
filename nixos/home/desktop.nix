{
  pkgs,
  ...
}:
{
  # Claude Code (`claude`) comes from Anthropic's native installer, which
  # self-updates in the background. It is unfree, so Nix caches never hold it
  # and every version bump blocked `up` on a slow origin download. nix-ld
  # (system/base.nix) supplies its loader; ~/.local/bin is on PATH via
  # shell.nix. Install: see nixos/APPS.md.

  services.mpris-proxy.enable = true;
  services.kdeconnect = {
    enable = true;
    # The bar has no tray; pair and share from the KDE Connect app.
    indicator = false;
  };
  home.pointerCursor = {
    enable = true;
    name = "macOS";
    package = pkgs.apple-cursor;
    size = 24;
    gtk.enable = true;
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
  gtk = {
    enable = true;
    # Inter is the closest freely licensed match for the macOS system font.
    font = {
      name = "Inter";
      size = 11;
    };
    # GTK 3 apps get the GTK 4 look, so both follow Noctalia's palette.
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
    iconTheme = {
      name = "WhiteSur-dark";
      package = pkgs.whitesur-icon-theme;
    };
    gtk3.extraCss = ''@import url("noctalia.css");'';
    gtk4.extraCss = ''@import url("noctalia.css");'';
  };

  # Everyday actions that are otherwise only a shortcut or a command, as apps
  # in the launcher.
  xdg.desktopEntries = {
    system-update = {
      name = "Update System";
      comment = "Update every app and the system, then apply it";
      icon = "system-software-update";
      exec = "kitty --hold --title \"Update System\" config-apply --update";
      categories = [ "System" ];
    };
    screenshot = {
      name = "Screenshot";
      comment = "Select an area; it is saved and copied";
      icon = "applets-screenshooter";
      exec = "noctalia msg screenshot-region";
      categories = [ "Utility" ];
      actions = {
        annotate = {
          name = "Select an area and draw on it";
          exec = "noctalia msg screenshot-region --annotate";
        };
        everything = {
          name = "Capture every screen";
          exec = "noctalia msg screenshot-fullscreen all";
        };
      };
    };
    color-picker = {
      name = "Color Picker";
      comment = "Pick a color on the screen and copy it";
      icon = "gcolor3";
      exec = "noctalia msg color-pick";
      categories = [ "Utility" ];
    };
  };
}
