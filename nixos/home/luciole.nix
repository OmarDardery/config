# Finder-style file manager defaults; GUI overrides stay writable outside Nix.
{ ... }:
{
  programs.luciole = {
    enable = true;
    package = null; # Installed by NixOS system/desktop.nix.
    checkConfig = false; # Validated in CI using the pinned Luciole binary.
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
        show_backups = false;
        compact_menus = true;
        use_ssd = true;
        color_scheme = "auto";
        background_opacity = 0.92;
        corner_radius_scale = 1.2;
        terminal_command = "kitty";
      };
    };
  };
}
