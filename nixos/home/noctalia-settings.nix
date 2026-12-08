# Shell preferences. Palettes, theme mode and the current wallpaper remain runtime state.
let
  display = import ../lib/display.nix;
  controlIcon =
    extra:
    {
      show_label = false;
      actions.left = "panel-toggle control-center";
    }
    // extra;
in
{
  idle = {
    behavior_order = [
      "lock"
      "screen-off"
      "suspend"
    ];
    pre_action_fade_seconds = 1.0;
    behavior = {
      lock = {
        enabled = true;
        timeout = 600;
        action = "lock";
      };
      suspend = {
        enabled = false;
        timeout = 1200;
        action = "lock_and_suspend";
      };
      screen-off = {
        enabled = true;
        timeout = 900;
        action = "screen_off";
      };
    };
  };
  battery.warning_threshold = 15;
  audio = {
    enable_volume_sounds = false;
    enable_screenshot_sounds = false;
    sound_volume = 0.25;
    spectrum_frame_rate = 30;
  };
  # macOS-style menu bar: edge-to-edge, translucent, at the top.
  bar.default = {
    position = "top";
    reserve_space = true;
    auto_hide = false;
    smart_auto_hide = false;

    thickness = 32;
    margin_edge = 0;
    margin_ends = 0;
    padding = 14;
    widget_spacing = 8;
    radius = 0;
    concave_edge_corners = false;
    background_opacity = 0.58;
    compositor_blur = true;
    border_width = 0.0;
    shadow = false;
    hover_highlight = true;
    capsule = false;

    # Menu, workspaces and focused app | pinned and running apps | Now
    # Playing (only while media plays), transient indicators, persistent
    # status, Control Center and the clock at the far right.
    start = [
      "launcher"
      "workspaces"
      "active_window"
    ];
    center = [ "taskbar" ];
    end = [
      "media"
      "privacy"
      "tray"
      "keyboard_layout"
      "volume"
      "bluetooth"
      "network"
      "battery"
      "notifications"
      "control-center"
      "clock"
    ];
  };
  # Tiles in macOS Control Center order; sliders and tabs are built in.
  control_center = {
    show_shortcut_labels = true;
    shortcuts = map (type: { inherit type; }) [
      "wifi"
      "bluetooth"
      "notification"
      "dark_mode"
      "nightlight"
      "caffeine"
      "power_profile"
      "keyboard_layout"
    ];
  };
  # Weather and night light use this location.
  location = {
    auto_locate = false;
    address = "Cairo, Egypt";
  };
  weather = {
    enabled = true;
    unit = "metric";
  };
  # macOS Sonoma-style widget grid on the laptop panel (logical 1600x1000),
  # aligned to x=32..396 so widgets never collide and the wallpaper stays open.
  desktop_widgets =
    let
      card = {
        background = true;
        background_color = "surface";
        background_opacity = 0.52;
        background_radius = 24.0;
        background_padding = 14.0;
        shadow = true;
      };
      widget = type: cx: cy: box_width: box_height: settings: {
        inherit
          type
          cx
          cy
          box_width
          box_height
          settings
          ;
        output = display.laptopModel;
        rotation = 0.0;
      };
    in
    {
      enabled = true;
      schema_version = 2;
      grid = {
        visible = true;
        cell_size = 16;
        major_interval = 4;
      };
      widget_order = [
        "desktop-clock"
        "desktop-weather"
        "desktop-calendar"
        "desktop-media"
      ];
      widget = {
        desktop-clock = widget "clock" 114.0 148.0 164.0 164.0 (
          card
          // {
            clock_style = "analog";
            circle = true;
            show_seconds = false;
          }
        );
        desktop-weather = widget "weather" 304.0 148.0 184.0 184.0 (
          card
          // {
            show_forecast = true;
            forecast_days = 2;
          }
        );
        # The calendar draws no text shadow.
        desktop-calendar = widget "calendar" 214.0 460.0 364.0 392.0 (
          builtins.removeAttrs card [ "shadow" ]
          // {
            show_events = false;
            show_week_numbers = false;
          }
        );
        # Appears cleanly below the calendar only while media is playing.
        desktop-media = widget "media_player" 214.0 736.0 364.0 116.0 (
          card
          // {
            layout = "horizontal";
            hide_when_no_media = true;
            album_art_background = true;
            album_art_blur = 28;
            audio_visualizer = true;
          }
        );
      };
    };
  # No dock: the bar's taskbar holds pinned and running apps. Disabled
  # explicitly so the upstream default cannot bring it back.
  dock.enabled = false;
  # Automatic sunset-to-sunrise Night Shift following [location].
  nightlight = {
    enabled = true;
    temperature_day = 6500;
    temperature_night = 4200;
  };
  notification = {
    follow_focused_output = true;
    max_visible = 3;
    position = "top_right";
    layer = "top";
    newest_on_edge = true;
    keep_dismissed_in_history = false;
    history_retention_hours = 72;
    background_opacity = 0.82;
    offset_x = 12;
    offset_y = 12;
    filter.discord = {
      match = "discord";
      play_sound = false;
      override_duration = 5000;
      allow_permanent = false;
    };
  };
  # Bottom-centre HUD, clear of notifications in the top-right corner.
  osd = {
    position = "bottom_center";
    hide_delay_ms = 1000;
    background_opacity = 0.82;
  };
  # macOS-style lock screen: frosted wallpaper, large clock at the top and a
  # slim password field low on the laptop panel. Other monitors keep the
  # default login box.
  lockscreen = {
    transition = [ "fade" ];
    transition_duration = 250.0;
    dnd = true;
    blur_intensity = 0.75;
    tint_intensity = 0.15;
  };
  lockscreen_widgets = {
    enabled = true;
    schema_version = 2;
    widget_order = [
      "lockscreen-clock"
      "lockscreen-login-box@laptop"
    ];
    # Logical coordinates on the 2560x1600 panel at 1.6x scale (1600x1000).
    widget.lockscreen-clock = {
      type = "clock";
      output = display.laptopModel;
      cx = 800.0;
      cy = 170.0;
      box_width = 520.0;
      box_height = 160.0;
      rotation = 0.0;
      settings = {
        clock_style = "digital";
        format = "{:%H:%M}";
        color = "on_surface";
        shadow = true;
        center_text = true;
        show_seconds = false;
      };
    };
    widget."lockscreen-login-box@laptop" = {
      type = "login_box";
      output = display.laptopModel;
      cx = 800.0;
      cy = 800.0;
      settings = {
        layout = "compact";
        show_session_buttons = false;
        show_media = false;
        show_weather = false;
        background_opacity = 0.55;
        background_radius = 20.0;
      };
    };
  };
  # Declarative plugin sources; Noctalia owns fetching, updates and runtime cache.
  plugins = {
    enabled = [ ];
    auto_update = "all";
    source = [
      {
        name = "official";
        kind = "git";
        location = "https://github.com/noctalia-dev/official-plugins";
        enabled = true;
      }
      {
        name = "community";
        kind = "git";
        location = "https://github.com/noctalia-dev/community-plugins";
        enabled = true;
      }
    ];
  };
  shell = {
    corner_radius_scale = 1.2;
    font_family = "Inter";
    polkit_agent = true;
    greeter_sync.auto_sync = true;
    setup_wizard_enabled = false;
    settings_window_translucent = true;
    umbriel_overview_type_to_launch_enabled = true;
    readline_shortcuts = true;
    keyboard_layout.custom_labels = {
      "English (US)" = "US";
      "Arabic" = "AR";
    };
    session.actions = [
      {
        action = "lock";
        shortcut = "1";
      }
      {
        action = "logout";
        shortcut = "2";
      }
      {
        action = "lock_and_suspend";
        shortcut = "3";
      }
      {
        action = "reboot";
        shortcut = "4";
      }
      {
        action = "shutdown";
        variant = "destructive";
        shortcut = "5";
      }
      {
        action = "suspend";
        shortcut = "6";
        command = "noctalia msg session lock-and-suspend";
      }
    ];
    animation = {
      enabled = true;
      speed = 1.15;
    };
    shadow.alpha = 0.35;
    panel = {
      launcher_placement = "floating";
      launcher_position = "center";
      clipboard_placement = "floating";
      clipboard_position = "center";
      open_near_click_launcher = false;
      open_near_click_wallpaper = true;
      transparency_mode = "glass";
      borders = true;
      border_width = 1.0;
      shadow = true;
      control_center_placement = "floating";
      control_center_position = "top_right";
      floating_offset = 12;
    };
    # One launcher for Spotlight and Launchpad (Super+Space or the bar's
    # launcher button): an app grid with search on top.
    launcher = {
      layout = "full";
      app_grid = true;
      default_view = "all";
      search_position = "top";
      width = 1000;
      show_app_actions = true;
      show_navigation_labels = false;
      show_settings_button = false;
      show_session_button = false;
    };
    # Cmd+Tab: a row of app icons in most-recently-used order.
    window_switcher = {
      style = "icons";
      mru = true;
      show_caption = true;
    };
    clipboard_auto_paste = "auto";
    clipboard_history_max_entries = 100;
    clipboard_keep_from_closed_apps = true;
    clipboard_confirm_clear_history = true;
  };
  wallpaper = {
    transition_on_startup = true;
    transition = [ "fade" ];
    transition_duration = 500.0;
    directory = "~/Pictures/Wallpapers";
  };
  widget = {
    launcher.glyph = "command";
    # Minimal workspace dots; the focused workspace stretches into a pill.
    workspaces = {
      style = "minimal";
      show_labels = false;
      hide_when_empty = false;
    };
    # Replaces the dock. Grouped by task: files | web, chat | notes |
    # development | office | games; other running apps follow.
    taskbar = {
      pinned = [
        "dev.noctalia.luciole"
        "app.zen_browser.zen"
        "com.discordapp.Discord"
        "com.github.xournalpp.xournalpp"
        "dev.zed.Zed"
        "kitty"
        "libreoffice-writer"
        "steam"
      ];
      show_running = true;
      pinned_opacity = 0.6;
      item_spacing = 6;
      icon_scale = 0.9;
      show_active_indicator = true;
      active_indicator_color = "primary";
      show_window_title = false;
      focused_output_only = true;
    };
    active_window = {
      display = "text_only";
      max_length = 260;
      title_scroll = "on_hover";
      show_empty_label = true;
      empty_label = "Desktop";
    };
    # Clicking the clock opens Notification Center, as on macOS.
    clock = {
      format = "{:%a %d %b  %H:%M}";
      actions.left = "panel-toggle notifications";
    };
    notifications.hide_when_no_unread = true;
    media = {
      peek = true;
      min_length = 0;
      max_length = 260;
      hide_artist = true;
      hide_when_no_media = true;
      title_scroll = "on_hover";
    };
    # Status icons open Control Center on click.
    network = controlIcon { };
    bluetooth = controlIcon { hide_when_no_connected_device = true; };
    volume = controlIcon { };
    privacy.hide_inactive = true;
    keyboard_layout = {
      hide_when_single_layout = true;
      show_glyph = false;
    };
    battery.display_mode = "graphic";
    control-center.glyph = "settings";
  };
}
