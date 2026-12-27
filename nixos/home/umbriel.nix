{
  config,
  lib,
  isLaptop,
  profile,
  ...
}:
let
  display = import ../lib/display.nix;
  once = action: {
    inherit action;
    repeat = false;
  };
  spawn = cmd: once "spawn ${cmd}";
  noctalia = cmd: spawn "noctalia msg ${cmd}";
  locked = command: {
    action = "spawn noctalia msg ${command}";
    allow_when_locked = true;
  };
  lockedOnce = command: (locked command) // { repeat = false; };
  wheel = action: {
    inherit action;
    cooldown_ms = 150;
  };
  rowAction = action: "window-${action}";
  windowPop = {
    style = "popin";
    curve = "spring:1,1200";
    scale = 0.92;
  };
  glyphs = {
    close = "#4D0000FF";
    minimize = "#995700FF";
    maximize = "#006500FF";
  };
in
{
  programs.umbriel = {
    enable = true;
    package = null;
    settings = {
      # No independent palette: Noctalia owns colors; native defaults before rendering.
      # Translucent title bars follow the palette; listed after it so they win.
      include.optional.files = [
        "${config.xdg.stateHome}/noctalia/theme/umbriel.toml"
        "${config.xdg.stateHome}/noctalia/theme/umbriel-title-bar.toml"
      ];
      general = {
        autostart = [ "noctalia" ];
        mod_key = "Super";
        show_cheatsheet = false;
        focus_on_activate = true;
      };
      input = {
        # Desktop-style focus and pointer controls.
        client_window_drag = true;
        mod_right_double_click = "maximize";
        keyboard = {
          layout = "us,ara";
          options = "grp:alt_shift_toggle";
          numlock_toggle = true;
        };
        touchpad = {
          tap = true;
          tap_and_drag = true;
          disable_while_typing = true;
          natural_scroll = true;
          # Two-finger click opens context menus, as on a Mac trackpad.
          click_method = "clickfinger";
          # Three fingers sideways switches spaces, up shows every window.
          # Four fingers keep Umbriel's defaults: up for spaces, down for windows.
          gestures.three_finger = {
            left = "workspaces";
            right = "workspaces";
            up = "overview_spread";
            down = "none";
          };
        };
        mouse.accel_profile = "flat";
        focus = {
          # Regular desktop focus: clicks, keybinds and activation only.
          follows_mouse = "off";
        };
        cursor = {
          theme = config.home.pointerCursor.name;
          size = config.home.pointerCursor.size;
          hide_when_typing = true;
        };
        # Confine the graphic tablet to whichever display has focus so dual-monitor
        # setups never stretch pen aspect ratio.
        tablet = {
          enabled = true;
          map_to_focused_output = true;
        };
      };
      workspaces = {
        back_and_forth = true;
      };
      overview = {
        zoom = 0.55;
        background_blur = true;
        workspace_wallpaper = true;
      };
      scratchpad = [
        { name = "stash"; }
        {
          name = "terminal";
          spawn_when_empty = "kitty --class scratchpad-terminal";
        }
        {
          name = "calculator";
          spawn_when_empty = "gnome-calculator";
        }
      ];
      # Mission Control: rest the pointer in the top-left corner to see every
      # window, with a strip of workspaces along the top.
      hot_corners.top_left = {
        enabled = true;
        delay_ms = 250;
        action = "overview-toggle spread";
      };
      layout = {
        # Windows float and snap by default, as on a Mac; Super+D switches the
        # current workspace to the scrolling strip.
        mode = "stacking";
        gap = 10;
        extent_presets = [
          0.33333
          0.5
          0.66667
        ];
        stacking = {
          drop_zones = true;
          # Dragging to the top edge fills the screen; other edges give halves
          # and corners give quarters.
          drop_zone_actions.top = "maximize";
        };
        scrolling = {
          default_extent_fraction = 0.5;
          center_focused = "on_overflow";
        };
        tabs = {
          default_display = "normal";
          wrap_focus = false;
        };
      };
      appearance = {
        prefer_no_csd = true;
        # Centered title with red/yellow/green buttons on the right
        # (listed from the title outward, so close sits at the edge).
        title_bar = {
          mode = "on";
          height = 32;
          font = "Inter Medium 10";
          title_align = "center";
          button_position = "right";
          buttons = [
            "minimize"
            "maximize"
            "close"
          ];
          button_size = 12;
          button_corner_radius = 6;
          button_gap = 8;
          button_padding = 12;
          button_glyph = "hover";
        };
        border_width = 1;
        outer_border_width = 0;
        corner_radius = 12;
        drag_opacity = 0.95;
        blur = {
          enabled = true;
          passes = 3;
          radius = 8;
          noise = 0.015;
          brightness = 1.0;
          contrast = 1.0;
          # Vibrancy: saturated frosted glass.
          saturation = 1.4;
        };
        shadow = {
          enabled = true;
          softness = 40;
          offset_x = 0;
          offset_y = 14;
        };
        tab_bar = {
          # A thin strip without titles.
          title_format = "";
          position = "right";
          height = 2;
          hide_when_single = true;
          tab_gap = 2;
          corner_radius = 4;
        };
      };
      # Traffic-light buttons. The main file applies after the Noctalia palette
      # include, so only these keys override it; bar and text colors stay themed.
      colors.title_bar = {
        close = "#FF5F57FF";
        close_glyph = glyphs.close;
        close_glyph_hover = glyphs.close;
        minimize = "#FEBC2EFF";
        minimize_glyph = glyphs.minimize;
        minimize_glyph_hover = glyphs.minimize;
        maximize = "#28C840FF";
        maximize_glyph = glyphs.maximize;
        maximize_glyph_hover = glyphs.maximize;
      };
      animation = {
        enabled = true;
        curve = "spring:1,1100";
        windows_in = windowPop;
        windows_out = windowPop;
        workspaces = {
          style = "slide";
          curve = "spring:1,1000";
        };
        overview = {
          curve = "spring:1,1000";
          workspace_curve = "spring:1,1100";
        };
        windows_drag.physics = false;
        border.curve = "spring:1,1000";
        dialogs.dim = 0.25;
        # Noctalia animates its own surfaces; doing it twice causes glitches.
        layers.enabled = false;
        scratchpad = {
          dim = 0.35;
          blur = true;
        };
      };
      environment = {
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
        QT_QPA_PLATFORM = "wayland";
        QT_QPA_PLATFORMTHEME = "kde";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        _JAVA_AWT_WM_NONREPARENTING = "1";
      };
      # Explicit navigation takes precedence over Umbriel's built-in bindings.
      keybinds = {
        "Mod+Shift+Escape" = once "cheatsheet-open";
        "Mod+T" = spawn "kitty";
        "Mod+Shift+F23" = spawn "kitty";
        "Mod+B" = spawn "brave-origin";
        "Mod+E" = spawn "luciole";
        "Mod+I" = spawn "zeditor";
        "Mod+Shift+X" = spawn "xournalpp";
        "Mod+Shift+C" = noctalia "color-pick";
        "Mod+Ctrl+E" = spawn "kitty nvim ${lib.escapeShellArg profile.configRepo}";
        "Mod+Shift+D" = spawn "nwg-displays";
        "Mod+grave" = once "scratchpad-toggle terminal";
        "Mod+Ctrl+Return" = once "scratchpad-toggle calculator";
        "Mod+Ctrl+P" = spawn "noctalia msg notification-dnd-set on && noctalia msg caffeine-enable";
        "Mod+Ctrl+Shift+P" = spawn "noctalia msg caffeine-disable && noctalia msg notification-dnd-set off";

        "Mod+Space" = noctalia "panel-toggle launcher";
        "Alt+Tab" = noctalia "window-switcher hold";
        "Mod+Alt+L" = noctalia "session lock";
        "Mod+Shift+Q" = noctalia "panel-toggle session";
        "Ctrl+Alt+Delete" = noctalia "panel-toggle session";
        "XF86PowerOff" = (lockedOnce "session lock") // {
          allow_when_inhibited = true;
        };
        "Mod+A" = noctalia "panel-toggle control-center";
        "Mod+Alt+A" = noctalia "panel-toggle control-center audio";
        "Mod+Alt+B" = noctalia "panel-toggle control-center bluetooth";
        "Mod+Ctrl+S" = noctalia "settings-toggle";
        "Mod+V" = noctalia "panel-toggle clipboard";
        "Mod+N" = noctalia "panel-toggle notifications";
        "Mod+Shift+N" = noctalia "notification-dnd-toggle";
        "Mod+Ctrl+N" = noctalia "notification-clear-active";
        "Mod+Alt+W" = noctalia "panel-toggle wallpaper";
        "Mod+Ctrl+Alt+W" = noctalia "settings-open theme";
        "Mod+Alt+C" = noctalia "caffeine-toggle";
        "Mod+Alt+N" = noctalia "nightlight-force-toggle";
        "Mod+Alt+D" = noctalia "theme-mode-toggle";
        "Mod+Alt+P" = noctalia "power-cycle";
        "Mod+Alt+E" = noctalia "panel-toggle launcher /emo";
        "Mod+Ctrl+Shift+R" = once "config-reload";

        "Print" = noctalia "screenshot-region";
        "Mod+Shift+S" = noctalia "screenshot-region";
        "Mod+Shift+A" = noctalia "screenshot-region --annotate";
        "Shift+Print" = noctalia "screenshot-fullscreen all";
        "Ctrl+Print" = noctalia "screenshot-window";
        "Alt+Print" = noctalia "screenshot-annotate";
        "Mod+P" = once "window-toggle-pinned";

        "XF86AudioRaiseVolume" = locked "volume-up";
        "XF86AudioLowerVolume" = locked "volume-down";
        "XF86AudioMute" = lockedOnce "volume-mute";
        "XF86AudioMicMute" = lockedOnce "mic-mute";
        "XF86AudioNext" = locked "media next";
        "XF86AudioPrev" = locked "media previous";
        "XF86AudioPlay" = lockedOnce "media toggle";
        "XF86AudioPause" = lockedOnce "media toggle";
        "XF86MonBrightnessUp" = locked "brightness-up";
        "XF86MonBrightnessDown" = locked "brightness-down";

        "Mod+Q" = once "window-close";
        "Mod+Left" = "window-focus-left";
        "Mod+Right" = "window-focus-right";
        "Mod+L" = "window-focus-right";
        "Mod+Up" = "workspace-previous";
        "Mod+K" = rowAction "focus-up";
        "Mod+Down" = "workspace-next";
        "Mod+J" = rowAction "focus-down";
        "Mod+Alt+Right" = "column-focus-tab-next";
        "Mod+Alt+Left" = "column-focus-tab-previous";
        # Halves of the screen, as with dragging to an edge.
        "Mod+Ctrl+Left" = "window-set-region left";
        "Mod+Ctrl+H" = "column-move-left";
        "Mod+Ctrl+Right" = "window-set-region right";
        "Mod+Ctrl+L" = "column-move-right";
        "Mod+Ctrl+Up" = once "window-toggle-maximize";
        "Mod+Ctrl+K" = rowAction "move-up";
        "Mod+Ctrl+Down" = "window-clear-region";
        "Mod+Ctrl+J" = rowAction "move-down";
        "Mod+Home" = "column-focus-first";
        "Mod+End" = "column-focus-last";
        "Mod+Ctrl+Home" = "column-move-to-first";
        "Mod+Ctrl+End" = "column-move-to-last";
        "Mod+Shift+Left" = "output-focus-left";
        "Mod+Shift+Right" = "output-focus-right";
        "Mod+Shift+Up" = "output-focus-up";
        "Mod+Shift+Down" = "output-focus-down";
        "Mod+Ctrl+Shift+Left" = "column-move-to-output-left";
        "Mod+Ctrl+Shift+Right" = "column-move-to-output-right";
        "Mod+Ctrl+Shift+Up" = "column-move-to-output-up";
        "Mod+Ctrl+Shift+Down" = "column-move-to-output-down";

        "Mod+WheelDown" = wheel (rowAction "focus-down");
        "Mod+WheelUp" = wheel (rowAction "focus-up");
        "Mod+Ctrl+WheelDown" = wheel "column-move-to-workspace-next";
        "Mod+Ctrl+WheelUp" = wheel "column-move-to-workspace-previous";
        "Mod+WheelRight" = "window-focus-right";
        "Mod+WheelLeft" = "window-focus-left";
        "Mod+Ctrl+WheelRight" = "column-move-right";
        "Mod+Ctrl+WheelLeft" = "column-move-left";
        "Mod+Shift+WheelDown" = "window-focus-right";
        "Mod+Shift+WheelUp" = "window-focus-left";
        "Mod+Ctrl+Shift+WheelDown" = "column-move-right";
        "Mod+Ctrl+Shift+WheelUp" = "column-move-left";
        "Mod+Ctrl+Tab" = "workspace-focus-last";

        # Window sizing and placement.
        "Mod+C" = "window-center";
        "Mod+Ctrl+C" = "column-center";
        "Mod+Minus" = "window-modify-primary-extent -0.05";
        "Mod+Equal" = "window-modify-primary-extent +0.05";
        "Mod+Shift+Minus" = "window-modify-secondary-extent -0.05";
        "Mod+Shift+Equal" = "window-modify-secondary-extent +0.05";
        "Mod+F" = once "window-toggle-maximize";
        "Mod+Shift+F" = once "window-toggle-fullscreen";
        "Mod+W" = once "column-toggle-tabbed";
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        "Mod+Alt+R" = "window-cycle-secondary-extent";
        "Mod+Ctrl+M" = once "window-toggle-maximize-to-edges";
        "Mod+Comma" = "window-consume-or-expel-left";
        "Mod+Period" = "window-consume-or-expel-right";
        "Mod+Ctrl+Comma" = "window-consume-from-left";
        "Mod+Ctrl+Period" = "window-consume-from-right";
        "Mod+Shift+Space" = once "window-move-to-scratchpad stash";
        "Mod+Ctrl+Space" = once "scratchpad-toggle stash";
        "Mod+Alt+Space" = once "window-restore-from-scratchpad stash";
        "Mod+Alt+Tab" = once "scratchpad-focus-next stash";
        "Mod+Alt+1" = once "workspace-set-layout scrolling";
        "Mod+Alt+2" = once "workspace-set-layout stacking";
        "Mod+D" = once "workspace-set-layout toggle scrolling stacking";
        "Mod+Escape" = (once "shortcuts-inhibit-toggle") // {
          allow_when_inhibited = true;
        };
        "Mod+Shift+P" = once "dpms-off";
        "Mod+O" = once "overview-toggle";
        "Mod+Shift+O" = once "overview-toggle spread";

        # macOS-style aliases.
        "Mod+Tab" = noctalia "window-switcher hold";
        "Mod+H" = once "window-minimize";
        "Mod+M" = once "window-minimize";
        "Mod+Alt+M" = once "window-restore-minimized";
        "Mod+Ctrl+F" = once "window-toggle-fullscreen";
        "Mod+Shift+3" = noctalia "screenshot-fullscreen all";
        "Mod+Shift+4" = noctalia "screenshot-region";
        "Mod+Shift+5" = noctalia "screenshot-annotate";
      }
      // lib.listToAttrs (
        lib.concatMap (n: [
          {
            name = "Mod+${toString n}";
            value = "workspace-switch ${toString n}";
          }
          {
            name = "Mod+Ctrl+${toString n}";
            value = "column-move-to-workspace ${toString n}";
          }
        ]) (lib.range 1 9)
      )
      // lib.optionalAttrs isLaptop {
        "Mod+Shift+M" = spawn "mirror-laptop";
        "Mod+Ctrl+Alt+T" = spawn "otd-gui";
      };
      window_rule = [
        # Cheap wallpaper-only blur behind every window, so translucent title
        # bars frost; later rules refine it per application.
        {
          match.app_id = ".*";
          blur = true;
          blur_optimized = true;
        }
        {
          match.app_id = "^scratchpad-terminal$";
          default_scratchpad = "terminal";
          default_focused = true;
          default_floating_size_px = {
            width = 1000;
            height = 620;
          };
        }
        {
          match.app_id = "^(org\\.gnome\\.Calculator|gnome-calculator)$";
          default_scratchpad = "calculator";
          default_focused = true;
        }
        {
          match.is_dialog = true;
          title_bar_buttons = [ "close" ];
        }
        {
          match.app_id = "^(kitty|scratchpad-terminal|dev\\.noctalia\\.luciole)$";
          blur_optimized = false;
        }
        {
          match.app_id = "^com\\.github\\.xournalpp\\.xournalpp$";
          default_maximize = true;
        }
        {
          match.app_id = "^(OpenTabletDriver|opentabletdriver)";
          default_floating = true;
          default_floating_size_px = {
            width = 960;
            height = 640;
          };
        }
        {
          match.app_id = "^(brave-origin|com\\.brave\\.Origin)";
          shadow = false;
        }
        # Retain Umbriel's shell and share-picker placement rules.
        {
          match.app_id = "^dev\\.noctalia\\.Noctalia$";
          default_floating = true;
          default_floating_size_px = {
            width = 1020;
            height = 900;
          };
        }
        {
          match.app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
          default_floating = true;
          default_floating_size_px = {
            width = 800;
            height = 600;
          };
        }
        {
          match.title = "^(Picture-in-Picture|Picture in picture)$";
          default_floating = true;
          default_maximize = false;
          default_position = {
            x = 20;
            y = 20;
            anchor = "bottom_right";
          };
        }
        {
          match.title = "^notificationtoasts_.+_desktop";
          default_position = {
            x = 0;
            y = 0;
            anchor = "bottom_right";
          };
          default_focused = false;
          default_pinned = true;
        }
      ];
      layer_rule = [
        {
          match.namespace = "^noctalia-(bar-[^\"]+|notification|panel|attached-panel|osd|window-switcher|desktop-widget-[^\"]*)$";
          blur = true;
          blur_ignore_alpha = 0.1;
          blur_popups = true;
          # Preserve live window content behind the shell, not wallpaper-only blur.
          blur_optimized = false;
        }
      ];
    }
    // lib.optionalAttrs isLaptop {
      output = {
        # Match the display identity, not the racing eDP connector number.
        ${display.laptopOutput} = {
          mode = "${toString display.laptopWidth}x${toString display.laptopHeight}@${toString display.laptopRefreshAC}";
          scale = display.laptopScale;
          # Workspaces sit side by side, like Spaces.
          workspace_axis = "horizontal";
          position = [
            0
            0
          ];
        };
        "HDMI-A-1" = {
          # Let each monitor/projector choose its preferred resolution and refresh.
          enabled = true;
          scale = 1.0;
          workspace_axis = "horizontal";
          position = [
            display.laptopLogicalWidth
            0
          ];
        };
      };
    };
  };
}
