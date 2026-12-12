{
  pkgs,
  inputs,
  ...
}:
{
  # Install WinBoat per user, without pulling in the obsolete Electron 40
  # package from the system's stable Nixpkgs.
  home.packages = [
    inputs.noctalia.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.winboat
  ];
  # Claude Code (`claude`) comes from Anthropic's native installer, which
  # self-updates in the background. It is unfree, so Nix caches never hold it
  # and every version bump blocked `up` on a slow origin download. nix-ld
  # (system/base.nix) supplies its loader; ~/.local/bin is on PATH via
  # shell.nix. Install: see nixos/APPS.md.

  services.mpris-proxy.enable = true;
  services.kdeconnect = {
    enable = true;
    # Tray icon in the menu bar for pairing, sharing and phone actions.
    indicator = true;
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
    # macOS Big Sur-style widgets, title bars and controls for GTK 3 apps.
    # GTK 4/libadwaita apps keep their own look with Noctalia's palette.
    theme = {
      name = "WhiteSur-Dark";
      package = pkgs.whitesur-gtk-theme.override {
        colorVariants = [ "dark" ];
        opacityVariants = [ "normal" ];
      };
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
}
