{ lib, ... }:
let
  assign = app: types: lib.genAttrs types (_: [ app ]);
in
{
  xdg.userDirs = {
    enable = true;
    package = null;
    createDirectories = true;
  };
  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      assign "dev.noctalia.luciole.desktop" [ "inode/directory" ]
      // assign "brave-origin.desktop" [
        "text/html"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ]
      // assign "org.gnome.Papers.desktop" [ "application/pdf" ]
      // assign "org.gnome.FileRoller.desktop" [
        "application/zip"
        "application/x-7z-compressed"
        "application/x-tar"
        "application/gzip"
        "application/x-xz"
        "application/zstd"
        "application/x-bzip2"
        "application/x-compressed-tar"
      ]
      // assign "imv.desktop" [
        "image/png"
        "image/jpeg"
        "image/webp"
        "image/gif"
        "image/avif"
        "image/svg+xml"
        "image/bmp"
        "image/tiff"
      ]
      // assign "mpv.desktop" [
        "video/mp4"
        "video/x-matroska"
        "video/webm"
        "video/quicktime"
        "audio/mpeg"
        "audio/flac"
        "audio/ogg"
        "audio/mp4"
        "audio/wav"
        "audio/opus"
      ]
      // assign "codium.desktop" [
        "text/plain"
        "text/markdown"
        "application/json"
      ]
      // assign "com.github.xournalpp.xournalpp.desktop" [ "application/x-xopp" ]
      // assign "gimp.desktop" [ "image/x-xcf" ];
  };
  # Hardware-accelerated Wayland video playback (keeps video decode on AMD VCN).
  xdg.configFile."mpv/mpv.conf".text = ''
    vo=gpu-next
    hwdec=auto-safe
    gpu-context=wayland
  '';
}
