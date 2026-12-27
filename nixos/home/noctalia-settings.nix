# Shell preferences. Colors come from palette.nix; plugins are pinned in
# ../pkgs/noctalia-plugins.nix.
let
  palette = import ./palette.nix;
  # Claude Code sessions and plan limits in the bar. Off, because it sends Claude
  # Code's own sign-in to Anthropic to read the limits. Set to true to use it.
  claudeSessions = false;
  display = import ../lib/display.nix;
in
{
  # Nothing in the bar shows these; the control center's System tab does.
  system.monitor = {
    cpu_poll_seconds = 5.0;
    memory_poll_seconds = 10.0;
    network_poll_seconds = 10.0;
    disk_poll_seconds = 60.0;
  };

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
  # Bar: edge-to-edge, solid black, always visible at the top.
  bar.default = {
    position = "top";
    reserve_space = true;
    thickness = 32;
    margin_edge = 0;
    margin_ends = 0;
    padding = 14;
    widget_spacing = 8;
    radius = 0;
    concave_edge_corners = false;
    background_opacity = 1.0;
    compositor_blur = false;
    border_width = 0.0;
    shadow = false;
    hover_highlight = true;

    # Launcher, workspaces and layout switch | pinned and running apps | status.
    # Privacy, recorder and notifications only appear when there is something
    # to show; Wi-Fi, Bluetooth and sound are in the control center.
    start = [
      "launcher"
      "workspaces"
      "layout"
    ];
    center = [ "taskbar" ];
    end = (if claudeSessions then [ "claude-sessions" ] else [ ]) ++ [
      "media"
      "privacy"
      "recorder"
      "notifications"
      "battery"
      "control-center"
      "clock"
    ];
  };
  # Six tiles fit; sliders and tabs are built in.
  control_center = {
    show_shortcut_labels = true;
    shortcuts = map (type: { inherit type; }) [
      "wifi"
      "bluetooth"
      "noctalia/screen_recorder:toggle"
      "notification"
      "nightlight"
      "caffeine"
    ];
  };
  # Weather and night light use this location.
  location = {
    address = "Cairo, Egypt";
  };
  weather = {
    enabled = true;
    unit = "metric";
  };
  # Nothing on the desktop.
  desktop_widgets.enabled = false;
  # No dock (off upstream by default): the bar's taskbar holds pinned and running apps.
  # Automatic sunset-to-sunrise night light following [location].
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
    background_opacity = 1.0;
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
    background_opacity = 1.0;
  };
  # Lock screen: plain background, large clock at the top and a
  # slim password field low on the laptop panel. Other monitors keep the
  # default login box.
  lockscreen = {
    transition = [ "fade" ];
    transition_duration = 250.0;
    dnd = true;
    blur_intensity = 0.0;
    tint_intensity = 0.0;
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
        background_opacity = 1.0;
        background_radius = 20.0;
      };
    };
  };
  # The source itself is added in noctalia.nix.
  plugins = {
    auto_update = "none";
    enabled = [
      "piero-93/battery-power-management"
      "noctalia/screen_recorder"
    ]
    ++ (if claudeSessions then [ "lfdominguez/claude-sessions" ] else [ ]);
  };
  plugin_settings = {
    "noctalia/screen_recorder" = {
      # The screen you are on, without a picker first.
      video_source = "focused";
      hide_inactive = true;
      copy_to_clipboard = true;
    };
    "piero-93/battery-power-management".color_performance = "primary";
  };
  shell = {
    corner_radius_scale = 1.2;
    font_family = "Inter";
    polkit_agent = true;
    # Every capture is saved and copied; Umbriel draws the selection.
    screenshot = {
      directory = "~/Pictures/Screenshots";
      save_to_file = true;
      copy_to_clipboard = true;
    };
    greeter_sync.auto_sync = true;
    setup_wizard_enabled = false;
    settings_window_translucent = false;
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
      speed = 1.6;
    };
    shadow.alpha = 0.35;
    panel = {
      launcher_placement = "floating";
      launcher_position = "center";
      clipboard_placement = "floating";
      clipboard_position = "center";
      open_near_click_wallpaper = true;
      transparency_mode = "solid";
      borders = true;
      border_width = 1.0;
      shadow = false;
      control_center_placement = "floating";
      control_center_position = "top_right";
      floating_offset = 12;
    };
    # Super+Space or the bar's launcher button: an app grid with search on top.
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
    # Alt+Tab: a row of app icons in most-recently-used order.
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
    transition_on_startup = false;
    transition = [ "fade" ];
    transition_duration = 250.0;
    directory = "~/Pictures/Wallpapers";
    fill_color = palette.desktop;
    default.path = "color:${palette.desktop}";
  };
  widget = {
    launcher.glyph = "search";
    # Click a number to go there, scroll to move along.
    workspaces = {
      focused_color = "primary";
      occupied_color = "secondary";
      empty_color = "outline_variant";
    };
    # The mouse way to press Super+D.
    layout = {
      type = "custom_button";
      glyph = "layout-dashboard";
      tooltip = "Tile or overlap windows on this workspace";
      actions.left = "exec umbriel msg workspace-set-layout toggle dwindle stacking";
    };
    # Replaces the dock. Grouped by task: files | web, chat | notes |
    # development | office | games; other running apps follow.
    taskbar = {
      pinned = [
        "dev.noctalia.luciole"
        "zen-beta"
        "com.discordapp.Discord"
        "com.github.xournalpp.xournalpp"
        "codium"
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
      focused_output_only = true;
    };
    # Clicking the clock opens notifications.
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
      # Only while something is playing.
      hide_when_idle = true;
      hide_when_no_media = true;
      title_scroll = "on_hover";
    };
    privacy.hide_inactive = true;
    recorder.type = "noctalia/screen_recorder:recorder";
    battery.type = "piero-93/battery-power-management:widget";
    control-center.glyph = "settings";
  }
  // (if claudeSessions then { claude-sessions.type = "lfdominguez/claude-sessions:bar"; } else { });
}
