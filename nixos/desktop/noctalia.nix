# The bar, launcher, control center, notifications, lock screen and idle timers.
{
  inputs,
  look,
  pkgs,
  ...
}:
let
  # One command for start and stop. The recording is a user service, so nothing
  # has to remember whether one is running.
  record-screen = pkgs.writeShellApplication {
    name = "record-screen";
    runtimeInputs = with pkgs; [
      libnotify
      systemd
    ];
    text = ''
      if systemctl --user --quiet is-active screen-recording; then
        systemctl --user stop screen-recording
        notify-send -a "Screen recording" "Recording saved" "It is in Videos/Recordings."
        exit
      fi
      mkdir -p ~/Videos/Recordings
      systemd-run --user --quiet --collect --unit=screen-recording --property=KillSignal=SIGINT \
        --setenv=PATH="$PATH" --setenv=WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
        gpu-screen-recorder -w screen -f 60 -a default_output \
        -o "$HOME/Videos/Recordings/$(date +%F_%H-%M-%S).mp4"
      notify-send -a "Screen recording" "Recording" "Super+Shift+R stops it."
    '';
  };

  panel = tab: "panel-toggle control-center ${tab}";
  # A number from the system monitor: plain text until it needs attention.
  reading = stat: width: {
    type = "sysmon";
    inherit stat;
    visualization = "none";
    label_min_width = width;
    highlight_color = "error";
    actions.left = panel "system";
  };
  group = id: members: {
    inherit id members;
    fill = "surface_container";
    border = "outline_variant";
    padding = 8;
    radius = 6;
    widget_spacing = 8;
  };
in
{
  programs.gpu-screen-recorder.enable = true;
  environment.systemPackages = [
    inputs.noctalia.packages.x86_64-linux.default
    record-screen
  ];

  hm = {
    imports = [ inputs.noctalia.homeModules.default ];

    # What its Settings window would save on top of this file. Read-only, so changes
    # made there last until the next login and this file always decides.
    xdg.stateFile."noctalia/settings.toml".text = "";

    programs.noctalia = {
      enable = true;
      package = null; # from the system, above
      checkConfig = false; # the tests check it with this Noctalia
      customPalettes.Matte = look.noctalia;
      settings = {
        theme = {
          mode = "dark";
          source = "custom";
          custom_palette = "Matte";
          # Apps get their colors in theme.nix.
          templates = {
            builtin_ids = [ ];
            community_ids = [ ];
          };
        };

        # Where you are | when it is | how the laptop is doing.
        bar.default = {
          position = "top";
          thickness = 38;
          capsule_radius = 6.0;
          padding = 10;
          widget_spacing = 10;
          margin_edge = 0;
          margin_ends = 0;
          radius = 0;
          concave_edge_corners = false;
          background_opacity = 1.0;
          compositor_blur = false;
          border_width = 0.0;
          shadow = false;
          hover_highlight = true;
          start = [
            "launcher"
            "workspaces"
            "layout"
            "active_window"
          ];
          center = [ "clock" ];
          end = [
            "media"
            "privacy"
            "tray"
            "group:load"
            "group:quick"
            "keyboard_layout"
            "group:energy"
            "screenshot"
            "record"
            "notifications"
            "control-center"
          ];
          capsule_group = [
            (group "load" [
              "cpu"
              "temperature"
              "memory"
            ])
            (group "quick" [
              "network"
              "bluetooth"
              "volume"
              "brightness"
            ])
            (group "energy" [
              "power_profile"
              "battery"
            ])
          ];
        };
        widget = {
          launcher.glyph = "search";
          workspaces = {
            focused_color = "primary";
            occupied_color = "outline_variant";
            empty_color = "surface";
            active_pill_size = 1.8;
          };
          layout = {
            type = "custom_button";
            glyph = "layout-dashboard";
            tooltip = "Tile or overlap windows here (Super+D)";
            actions.left = "exec umbriel msg workspace-set-layout toggle dwindle stacking";
          };
          active_window = {
            max_length = 280;
            title_scroll = "on_hover";
          };
          clock = {
            format = "{:%a %-d %b   %H:%M}";
            actions.left = panel "calendar";
          };
          media = {
            max_length = 180;
            hide_artist = true;
            hide_when_idle = true;
            hide_when_no_media = true;
            title_scroll = "on_hover";
          };
          privacy.hide_inactive = true;
          tray.drawer = true;
          cpu = reading "cpu_usage" 28;
          temperature = reading "cpu_temp" 34;
          memory = reading "ram_pct" 28;
          network = {
            show_label = false;
            vpn_status = "both";
          };
          bluetooth.show_label = false;
          volume.show_label = true;
          brightness.show_label = false;
          keyboard_layout.show_glyph = false;
          battery.actions.left = panel "power";
          record = {
            type = "custom_button";
            glyph = "video";
            tooltip = "Record the screen, or stop (Super+Shift+R)";
            actions.left = "exec record-screen";
          };
          control-center.glyph = "adjustments-horizontal";
        };
        # Often enough to be useful, rarely enough for the battery.
        system.monitor = {
          cpu_poll_seconds = 5.0;
          memory_poll_seconds = 10.0;
          network_poll_seconds = 10.0;
          disk_poll_seconds = 60.0;
        };

        control_center.shortcuts = map (type: { inherit type; }) [
          "wifi"
          "bluetooth"
          "notification"
          "nightlight"
          "caffeine"
          "power_profile"
        ];
        location.address = "Cairo, Egypt"; # weather, and sunset for the night light
        weather.enabled = true;
        nightlight = {
          enabled = true;
          temperature_day = 6500;
          temperature_night = 4200;
        };
        desktop_widgets.enabled = false;

        # Videos, presentations and games hold all three back.
        idle = {
          behavior_order = [
            "lock"
            "screen-off"
            "sleep"
          ];
          pre_action_fade_seconds = 1.0;
          behavior = {
            lock = {
              enabled = true;
              timeout = 600;
              action = "lock";
            };
            screen-off = {
              enabled = true;
              timeout = 900;
              action = "screen_off";
            };
            # On battery only.
            sleep = {
              enabled = true;
              timeout = 1200;
              action = "command";
              command = "grep -q 1 /sys/class/power_supply/A*/online || noctalia msg session lock-and-suspend";
            };
          };
        };
        battery.warning_threshold = 15;
        audio = {
          enable_volume_sounds = false;
          enable_screenshot_sounds = false;
        };

        notification = {
          follow_focused_output = true;
          max_visible = 3;
          position = "top_right";
          newest_on_edge = true;
          history_retention_hours = 72;
          background_opacity = 1.0;
          offset_x = look.gap;
          offset_y = look.gap;
          filter.discord = {
            match = "discord";
            play_sound = false;
            override_duration = 5000;
            allow_permanent = false;
          };
        };
        osd = {
          position = "bottom_center";
          hide_delay_ms = 1000;
          background_opacity = 1.0;
        };

        wallpaper = {
          transition_on_startup = false;
          fill_color = look.desktop;
          default.path = "color:${look.desktop}";
        };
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
          widget.lockscreen-clock = {
            type = "clock";
            output = look.screen.model;
            cx = look.screen.width / 2.0;
            cy = 170.0;
            box_width = 520.0;
            box_height = 160.0;
            rotation = 0.0;
            settings = {
              clock_style = "digital";
              format = "{:%H:%M}";
              color = "on_surface";
              shadow = false;
              center_text = true;
              show_seconds = false;
            };
          };
          widget."lockscreen-login-box@laptop" = {
            type = "login_box";
            output = look.screen.model;
            cx = look.screen.width / 2.0;
            cy = look.screen.height * 0.8;
            settings = {
              layout = "compact";
              show_session_buttons = false;
              show_media = false;
              show_weather = false;
              background_opacity = 1.0;
              background_radius = 0.0 + look.radius;
            };
          };
        };

        shell = {
          font_family = look.font;
          date_format = "%A %-d %B";
          polkit_agent = true;
          setup_wizard_enabled = false;
          settings_window_translucent = false;
          umbriel_overview_type_to_launch_enabled = true;
          readline_shortcuts = true;
          greeter_sync.auto_sync = true; # colors for the login screen
          screenshot = {
            directory = "~/Pictures/Screenshots";
            save_to_file = true;
            copy_to_clipboard = true;
          };
          keyboard_layout.custom_labels = {
            "English (US)" = "EN";
            "Arabic" = "ع";
          };
          animation = {
            enabled = true;
            speed = 1.6;
          };
          panel = {
            transparency_mode = "solid";
            borders = true;
            border_width = 1.0;
            shadow = false;
            launcher_placement = "floating";
            launcher_position = "center";
            clipboard_placement = "floating";
            clipboard_position = "center";
            control_center_placement = "floating";
            control_center_position = "top_right";
            session_placement = "floating";
            session_position = "center";
            floating_offset = look.gap;
          };
          launcher = {
            layout = "simple";
            categories = false;
            search_position = "top";
            show_app_actions = true;
            show_navigation_labels = false;
            show_settings_button = false;
            show_session_button = false;
          };
          window_switcher = {
            style = "icons";
            mru = true;
            show_caption = true;
          };
          clipboard_auto_paste = "auto";
          clipboard_history_max_entries = 100;
          clipboard_keep_from_closed_apps = true;
          clipboard_confirm_clear_history = true;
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
              shortcut = "5";
              variant = "destructive";
            }
          ];
        };
      };
    };
  };
}
