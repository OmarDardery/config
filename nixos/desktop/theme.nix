# The look from ../look.nix, handed to every app: fonts, cursor, icons, GTK and Qt.
{
  config,
  inputs,
  lib,
  look,
  pkgs,
  ...
}:
let
  # Every color role that Noctalia's templates know, in terms of the ones in look.nix.
  roles =
    let
      base = removeAttrs look.noctalia.dark [ "terminal" ];
      term = look.noctalia.dark.terminal;
      accents = {
        primary = "#21324c";
        secondary = "#2b2b2f";
        tertiary = "#323c4c";
        error = "#4c2422";
      };
    in
    base
    // lib.concatMapAttrs (name: container: {
      "${name}_container" = container;
      "on_${name}_container" = base.${name};
      "${name}_fixed" = base.${name};
      "${name}_fixed_dim" = base.${name};
      "on_${name}_fixed" = base."on_${name}";
      "on_${name}_fixed_variant" = base."on_${name}";
    }) accents
    // {
      source_color = look.blue;
      surface_tint = look.blue;
      surface_dim = look.black;
      surface_bright = look.active;
      surface_variant = look.raised;
      surface_container_lowest = look.black;
      surface_container_low = look.desktop;
      surface_container_high = look.hover;
      surface_container_highest = look.active;
      outline = look.line;
      shadow = look.black;
      scrim = look.black;
      background = look.black;
      on_background = look.cream;
      inverse_surface = look.cream;
      inverse_on_surface = look.desktop;
      inverse_primary = look.navy;
    }
    // lib.mapAttrs' (name: lib.nameValuePair "terminal_${name}") (
      removeAttrs term [
        "normal"
        "bright"
      ]
    )
    // lib.mapAttrs' (name: lib.nameValuePair "terminal_normal_${name}") term.normal
    // lib.mapAttrs' (name: lib.nameValuePair "terminal_bright_${name}") term.bright;

  colors = pkgs.writeText "colors.json" (
    builtins.toJSON {
      dark = roles;
      light = roles;
    }
  );
  # Noctalia's own templates, filled in while building, so nothing is written later.
  themes = pkgs.runCommand "matte-themes" { } ''
    export HOME=$TMPDIR
    mkdir $out
    fill() {
      ${lib.getExe inputs.noctalia.packages.x86_64-linux.default} theme --theme-json ${colors} \
        -r "${inputs.noctalia}/assets/templates/$1:$out/$2"
    }
    fill gtk/gtk3.css gtk3.css
    fill gtk/gtk4.css gtk4.css
    fill kde/kcolorscheme.colors kdeglobals
    fill btop/btop.theme btop.theme
    fill luciole/colors.toml luciole.toml
    sed -i '/noctalia-extensions/d' $out/gtk*.css
    printf '\n[Icons]\nTheme=Papirus-Dark\n' >> $out/kdeglobals
  '';
in
{
  fonts = {
    packages = with pkgs; [
      inter
      nerd-fonts.jetbrains-mono
      noto-fonts # Arabic, among others
      noto-fonts-color-emoji
    ];
    fontDir.enable = true;
    fontconfig = {
      hinting.style = "slight";
      subpixel.rgba = "rgb";
      defaultFonts = {
        sansSerif = [
          look.font
          "Noto Sans"
          "Noto Sans Arabic"
        ];
        serif = [ "Noto Serif" ];
        monospace = [ look.mono ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
  # Flatpaks look for fonts here, and cannot follow links into the Nix store.
  # https://wiki.nixos.org/wiki/Fixes_for_non-Nix_applications
  fileSystems."/usr/share/fonts" = {
    device = "${config.system.path}/share/X11/fonts";
    fsType = "fuse.bindfs";
    options = [
      "ro"
      "resolve-symlinks"
      "x-gvfs-hide"
    ];
  };

  qt = {
    enable = true;
    platformTheme = "kde";
    style = "breeze";
  };

  hm = {
    home.pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Ice";
      package = pkgs.bibata-cursors;
      size = 24;
      gtk.enable = true;
    };
    dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
    gtk = {
      enable = true;
      font = {
        name = look.font;
        size = 11;
      };
      theme = {
        name = "adw-gtk3-dark";
        package = pkgs.adw-gtk3;
      };
      iconTheme = {
        name = "Papirus-Dark";
        package = pkgs.papirus-icon-theme;
      };
      gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
      gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
      gtk3.extraCss = ''@import url("file://${themes}/gtk3.css");'';
      gtk4.extraCss = ''@import url("file://${themes}/gtk4.css");'';
    };
    xdg.configFile = {
      "kdeglobals".source = "${themes}/kdeglobals";
      "btop/themes/noctalia.theme".source = "${themes}/btop.theme";
      "luciole/colors.toml".source = "${themes}/luciole.toml";
    };
  };
}
