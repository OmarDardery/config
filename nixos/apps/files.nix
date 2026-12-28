# The file manager, archives, disks, and which app opens what.
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  opens = app: types: lib.genAttrs types (_: [ "${app}.desktop" ]);
in
{
  imports = [ inputs.luciole.nixosModules.default ];

  programs.luciole = {
    enable = true;
    # GCC 16 warns about code that is fine, and upstream turns warnings into errors.
    package = inputs.luciole.packages.x86_64-linux.default.overrideAttrs (old: {
      mesonFlags = (old.mesonFlags or [ ]) ++ [ "-Dwerror=false" ];
    });
  };
  # Trash, phones and network folders.
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  services.udev.packages = [ pkgs.libmtp.out ];

  environment.systemPackages = with pkgs; [
    file-roller
    ffmpegthumbnailer
    gnome-disk-utility
    seahorse
    sshfs
    zip
    unzip
    _7zz
  ];

  hm = {
    imports = [ inputs.luciole.homeModules.default ];
    programs.luciole = {
      enable = true;
      package = null; # from the system, above
      checkConfig = false; # the tests check it with this Luciole
      settings = {
        schema_version = 1;
        browser = {
          view_mode = "miller";
          remember_folder_views = true;
          show_preview = true;
          chooser_show_preview = true;
          chooser_start_folder = "last";
          always_show_status_bar = true;
          always_show_tab_bar = false;
          filename_truncation = "middle";
          compact_menus = true;
          use_ssd = true;
          background_opacity = 1.0;
          terminal_command = "kitty";
        };
      };
    };
    # What its Settings window would save on top. Read-only, so this file decides.
    xdg.configFile."luciole/settings.toml".text = "";

    xdg.userDirs = {
      enable = true;
      package = null;
      createDirectories = true;
    };
    xdg.mimeApps = {
      enable = true;
      defaultApplications =
        opens "dev.noctalia.luciole" [ "inode/directory" ]
        // opens "zen-beta" [
          "text/html"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
        ]
        // opens "org.gnome.Papers" [ "application/pdf" ]
        // opens "com.github.xournalpp.xournalpp" [ "application/x-xopp" ]
        // opens "codium" [
          "text/plain"
          "text/markdown"
          "application/json"
        ]
        // opens "gimp" [ "image/x-xcf" ]
        // opens "imv" (
          map (type: "image/${type}") [
            "png"
            "jpeg"
            "webp"
            "gif"
            "avif"
            "svg+xml"
            "bmp"
            "tiff"
          ]
        )
        // opens "mpv" (
          map (type: "video/${type}") [
            "mp4"
            "x-matroska"
            "webm"
            "quicktime"
          ]
          ++ map (type: "audio/${type}") [
            "mpeg"
            "flac"
            "ogg"
            "mp4"
            "wav"
            "opus"
          ]
        )
        // opens "org.gnome.FileRoller" (
          map (type: "application/${type}") [
            "zip"
            "x-7z-compressed"
            "x-tar"
            "gzip"
            "x-xz"
            "zstd"
            "x-bzip2"
            "x-compressed-tar"
          ]
        );
    };
  };
}
