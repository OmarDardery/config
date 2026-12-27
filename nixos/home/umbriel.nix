{
  config,
  lib,
  isLaptop,
  profile,
  ...
}:
let
  display = import ../lib/display.nix;
  palette = import ./palette.nix;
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
  # Laptop: numbers belong to the whole desktop, so 3 is always the same
  # workspace, on whichever screen it is. Umbriel reads a bare number as a name,
  # and only outputs with named workspaces have those; elsewhere use the position.
  workspace = n: if isLaptop then "${toString n} --create" else "--index ${toString n}";
  # The arrow keys and Vim's H/J/K/L do the same.
  directions = [
    {
      keys = [
        "Left"
        "H"
      ];
      to = "left";
    }
    {
      keys = [
        "Down"
        "J"
      ];
      to = "down";
    }
    {
      keys = [
        "Up"
        "K"
      ];
      to = "up";
    }
    {
      keys = [
        "Right"
        "L"
      ];
      to = "right";
    }
  ];
  windowPop = {
    style = "popin";
    curve = "spring:1,1900";
    scale = 0.97;
  };
in
{
  programs.umbriel = {
    enable = true;
    package = null;
    settings = {
      # Noctalia renders the colors from palette.nix into this file.
      include.optional.files = [
        "${config.xdg.stateHome}/noctalia/theme/umbriel.toml"
      ];
      general = {
        mod_key = "Super";
        show_cheatsheet = false;
        focus_on_activate = true;
      };
      input = {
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
          # Two-finger click opens context menus, not a corner of the pad.
          click_method = "clickfinger";
          # Sideways switches workspace, up shows every open window.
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
        background_blur = false;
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
      layout = {
        # Windows share the screen without overlapping. Super+D switches the
        # current workspace to free, overlapping windows and back.
        mode = "dwindle";
        gap = 8;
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
        # A split stays side by side or stacked until Super+S turns it.
        dwindle.preserve_split = true;
      };
      appearance = {
        prefer_no_csd = true;
        # Tiles need no title bar. Floating windows get a plain one (window_rule)
        # so they can be moved, maximized and closed with the mouse.
        title_bar = {
          mode = "off";
          height = 28;
          font = "Inter Medium 10";
          button_glyph = "always";
          button_background = false;
        };
        border_width = 2;
        outer_border_width = 0;
        corner_radius = 8;
        drag_opacity = 1.0;
        # Flat and opaque: no blur or glass anywhere.
        blur.enabled = false;
        shadow = {
          enabled = true;
          softness = 28;
          offset_x = 0;
          offset_y = 10;
        };
      };
      # The main file applies after the Noctalia palette include, so only these
      # keys override it. Unfocused windows need a visible edge on black.
      colors.border.unfocused = "${palette.line}FF";
      colors.title_bar =
        lib.genAttrs [
          "close_glyph"
          "maximize_glyph"
          "minimize_glyph"
        ] (_: "${palette.creamMuted}FF")
        // {
          close_glyph_hover = "${palette.red}FF";
          maximize_glyph_hover = "${palette.cream}FF";
          minimize_glyph_hover = "${palette.cream}FF";
        };
      animation = {
        enabled = true;
        curve = "spring:1,1700";
        windows_in = windowPop;
        windows_out = windowPop;
        workspaces = {
          style = "slide";
          curve = "spring:1,1600";
        };
        overview = {
          curve = "spring:1,1600";
          workspace_curve = "spring:1,1700";
        };
        windows_drag.physics = false;
        border.curve = "spring:1,1600";
        dialogs.dim = 0.25;
        # Noctalia animates its own surfaces; doing it twice causes glitches.
        layers.enabled = false;
        scratchpad = {
          dim = 0.35;
          blur = false;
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
        "Mod+Return" = spawn "kitty";
        "Mod+T" = spawn "kitty";
        "Mod+Shift+F23" = spawn "kitty";
        "Mod+B" = spawn "zen-beta";
        "Mod+E" = spawn "luciole";
        "Mod+I" = spawn "codium";
        "Mod+Shift+X" = spawn "xournalpp";
        "Mod+Shift+C" = noctalia "color-pick";
        "Mod+Ctrl+E" = spawn "codium ${lib.escapeShellArg profile.configRepo}";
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

        # Windows: Mod+arrows focuses, Mod+Shift+arrows moves (generated below).
        "Mod+Q" = once "window-close";
        "Mod+F" = once "window-toggle-maximize";
        "Mod+Shift+F" = once "window-toggle-fullscreen";
        "Mod+Ctrl+F" = once "window-toggle-maximize-to-edges";
        "Mod+G" = once "window-toggle-floating";
        "Mod+C" = "window-center";
        "Mod+Minus" = "window-modify-primary-extent -0.05";
        "Mod+Equal" = "window-modify-primary-extent +0.05";
        "Mod+Shift+Minus" = "window-modify-secondary-extent -0.05";
        "Mod+Shift+Equal" = "window-modify-secondary-extent +0.05";
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        # Hiding works on tiled windows too, unlike minimizing.
        "Mod+M" = once "window-toggle-scratchpad stash";
        "Mod+Shift+M" = once "scratchpad-toggle stash";

        # Layout of the current workspace.
        "Mod+D" = once "workspace-set-layout toggle dwindle stacking";
        "Mod+S" = once "layout-toggle-split";
        # Stacking: halves of the screen, as with dragging to an edge.
        "Mod+Ctrl+Left" = "window-set-region left";
        "Mod+Ctrl+Right" = "window-set-region right";
        "Mod+Ctrl+Up" = "window-set-region top";
        "Mod+Ctrl+Down" = "window-set-region bottom";
        "Mod+Ctrl+BackSpace" = "window-clear-region";

        # Workspaces: Mod+1-9 goes there, Mod+Shift+1-9 takes the window along
        # (generated below).
        "Mod+Tab" = once "workspace-focus-last";
        "Mod+Comma" = "workspace-previous";
        "Mod+Period" = "workspace-next";
        "Mod+Shift+Comma" = "window-move-to-workspace-previous";
        "Mod+Shift+Period" = "window-move-to-workspace-next";
        "Mod+WheelUp" = wheel "workspace-previous";
        "Mod+WheelDown" = wheel "workspace-next";
        "Mod+Shift+WheelUp" = wheel "window-move-to-workspace-previous";
        "Mod+Shift+WheelDown" = wheel "window-move-to-workspace-next";
        "Mod+O" = once "overview-toggle";
        "Mod+Shift+O" = once "overview-toggle spread";
        # The whole workspace to the other screen.
        "Mod+Ctrl+O" = once "workspace-move-to-output-next";

        "Mod+Escape" = (once "shortcuts-inhibit-toggle") // {
          allow_when_inhibited = true;
        };
        "Mod+Shift+P" = once "dpms-off";
        # Built-in bindings that do nothing in these two layouts.
        "Mod+W" = "unbind";
        "Mod+Ctrl+Comma" = "unbind";
        "Mod+Ctrl+Period" = "unbind";
      }
      // lib.listToAttrs (
        lib.concatMap (n: [
          (lib.nameValuePair "Mod+${toString n}" "workspace-switch ${workspace n}")
          (lib.nameValuePair "Mod+Shift+${toString n}" "window-move-to-workspace ${workspace n}")
          (lib.nameValuePair "Mod+KP_${toString n}" "workspace-switch ${workspace n}")
          (lib.nameValuePair "Mod+Shift+KP_${toString n}" "window-move-to-workspace ${workspace n}")
        ]) (lib.range 1 9)
        # At the edge, both carry on to the other screen.
        ++ lib.concatMap (
          { keys, to }:
          lib.concatMap (key: [
            (lib.nameValuePair "Mod+${key}" "window-focus-or-output-${to}")
            (lib.nameValuePair "Mod+Shift+${key}" "window-move-or-output-${to}")
          ]) keys
        ) directions
      )
      // lib.optionalAttrs isLaptop {
        "Mod+Alt+M" = spawn "mirror-laptop";
        "Mod+Ctrl+Alt+T" = spawn "otd-gui";
      };
      window_rule = [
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
          match.is_floating = true;
          title_bar = "on";
        }
        {
          match.is_dialog = true;
          title_bar_buttons = [ "close" ];
        }
        {
          match.app_id = "^com\\.github\\.xournalpp\\.xournalpp$";
          default_maximize = true;
        }
        {
          match.app_id = "^(OpenTabletDriver|opentabletdriver|nwg-displays)";
          default_floating = true;
          default_floating_size_px = {
            width = 960;
            height = 640;
          };
        }
        {
          match.app_id = "^zen-beta$";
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
          title_bar = "off";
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
    }
    // lib.optionalAttrs isLaptop {
      output = {
        # Match the display identity, not the racing eDP connector number.
        ${display.laptopOutput} = {
          mode = "${toString display.laptopWidth}x${toString display.laptopHeight}@${toString display.laptopRefreshAC}";
          scale = display.laptopScale;
          # Five are always there; 6 to 9 exist while they hold a window.
          workspaces = map toString (lib.range 1 5);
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
          # Takes the lowest free number, 6, when it is plugged in.
          workspaces = "global";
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
