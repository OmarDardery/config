# Windows, workspaces and shortcuts.
#
# Each modifier has one job:
#   Super          go there, open it
#   Super+Shift    take the window along
#   Super+Ctrl     change its size
{
  inputs,
  lib,
  look,
  pkgs,
  ...
}:
let
  once = action: {
    inherit action;
    repeat = false;
  };
  run = command: once "spawn ${command}";
  shell = command: run "noctalia msg ${command}";
  # Volume, brightness and media also work on the lock screen; holding repeats.
  media = command: {
    action = "spawn noctalia msg ${command}";
    allow_when_locked = true;
  };
  scroll = action: {
    inherit action;
    cooldown_ms = 150;
  };
  # The arrows, or H J K L.
  directions = {
    left = [
      "Left"
      "H"
    ];
    down = [
      "Down"
      "J"
    ];
    up = [
      "Up"
      "K"
    ];
    right = [
      "Right"
      "L"
    ];
  };
  arrows =
    make:
    lib.concatMapAttrs (
      direction: keys: lib.mergeAttrsList (map (key: make key direction) keys)
    ) directions;
  numbers = make: lib.mergeAttrsList (map (n: make (toString n)) (lib.range 1 6));

  pop = {
    style = "popin";
    curve = "spring:1,1900";
    scale = 0.97;
  };

  # Shows the laptop's screen on the other one.
  mirror-laptop = pkgs.writeShellApplication {
    name = "mirror-laptop";
    runtimeInputs = [
      pkgs.jq
      pkgs.wl-mirror
    ];
    text = ''
      screens=$(umbriel outputs --json)
      laptop=$(jq -r '.[] | select(.model == "${look.screen.model}") | .name' <<<"$screens")
      other=$(jq -r 'first(.[] | select(.enabled and .model != "${look.screen.model}")) | .name' <<<"$screens")
      [[ -n "$laptop" && -n "$other" ]] || {
        notify-send "Nothing to mirror to" "Plug in the second screen first."
        exit 1
      }
      exec wl-mirror --fullscreen-output "$other" "$laptop"
    '';
  };
in
{
  imports = [ inputs.umbriel.nixosModules.default ];

  programs.umbriel.enable = true;
  # X11 apps, such as Steam, work too: Umbriel starts XWayland when one asks.
  environment.systemPackages = [
    pkgs.nwg-displays
    mirror-laptop
  ];

  hm.imports = [ inputs.umbriel.homeModules.default ];
  hm.programs.umbriel = {
    enable = true;
    package = null; # from the system, above
    settings = {
      general = {
        mod_key = "Super";
        show_cheatsheet = false;
        focus_on_activate = true;
        autostart = [ "noctalia" ];
      };

      # Windows tile without overlapping. Super+D lets one workspace overlap instead.
      layout = {
        mode = "dwindle";
        dwindle.preserve_split = true;
        gap = look.gap;
        extent_presets = [
          0.33333
          0.5
          0.66667
        ];
        stacking = {
          drop_zones = true;
          drop_zone_actions.top = "maximize";
        };
      };
      workspaces.back_and_forth = true;
      output = {
        ${look.screen.output} = {
          mode = "${look.screen.mode}@${toString look.screen.refresh}";
          scale = look.screen.scale;
          workspaces = map toString (lib.range 1 5);
          workspace_axis = "horizontal";
          position = [
            0
            0
          ];
        };
        # A monitor or projector gets workspace 6.
        "HDMI-A-1" = {
          scale = 1.0;
          workspaces = "global";
          workspace_axis = "horizontal";
          position = [
            look.screen.width
            0
          ];
        };
      };

      input = {
        client_window_drag = true;
        mod_right_double_click = "maximize";
        # The window under the pointer takes the keyboard, but does not jump to
        # the front. "off" waits for a click.
        focus = {
          follows_mouse = "sloppy";
          hover_raises = false;
        };
        keyboard = {
          layout = "us,ara";
          options = "grp:alt_shift_toggle";
          numlock_toggle = true;
          repeat_delay = 300;
          repeat_rate = 35;
        };
        touchpad = {
          tap = true;
          tap_and_drag = true;
          disable_while_typing = true;
          natural_scroll = true;
          click_method = "clickfinger";
          gestures.three_finger = {
            left = "workspaces";
            right = "workspaces";
            up = "overview_spread";
            down = "none";
          };
        };
        mouse.accel_profile = "flat";
        cursor = {
          theme = "Bibata-Modern-Ice";
          size = 24;
          hide_when_typing = true;
        };
        tablet = {
          enabled = true;
          map_to_focused_output = true;
        };
      };

      appearance = {
        prefer_no_csd = true;
        border_width = 2;
        outer_border_width = 0;
        corner_radius = look.radius;
        drag_opacity = 1.0;
        blur.enabled = false;
        # Only floating windows cast a shadow or have a title bar; see window_rule.
        shadow = {
          enabled = true;
          softness = 28;
          offset_x = 0;
          offset_y = 10;
        };
        title_bar = {
          mode = "off";
          height = 28;
          font = "${look.font} Medium 10";
          button_glyph = "always";
          button_background = false;
        };
      };
      overview = {
        zoom = 0.55;
        background_blur = false;
        workspace_wallpaper = true;
      };
      colors = with look; {
        background = desktop;
        text_primary = cream;
        text_muted = muted;
        accent_primary = blue;
        accent_secondary = cream;
        warning = yellow;
        error = red;
        insert_hint = "${blue}80";
        backdrop = desktop;
        border = {
          focused = blue;
          unfocused = line;
          outer = desktop;
        };
        overview = {
          background_tint = "${black}88";
          badge = blue;
          workspace_background = desktop;
        };
        title_bar = {
          background = raised;
          background_unfocused = black;
          text = cream;
          text_unfocused = muted;
          close_glyph = muted;
          close_glyph_hover = red;
          maximize_glyph = muted;
          maximize_glyph_hover = cream;
          minimize_glyph = muted;
          minimize_glyph_hover = cream;
        };
      };
      animation = {
        enabled = true;
        curve = "spring:1,1700";
        windows_in = pop;
        windows_out = pop;
        workspaces.style = "slide";
        windows_drag.physics = false;
        dialogs.dim = 0.25;
        layers.enabled = false; # Noctalia moves its own panels
        scratchpad = {
          dim = 0.35;
          blur = false;
        };
      };

      environment = {
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
        QT_QPA_PLATFORM = "wayland";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        _JAVA_AWT_WM_NONREPARENTING = "1";
      };

      # Windows that wait out of sight until you call them.
      scratchpad = [
        { name = "stash"; }
        {
          name = "terminal";
          spawn_when_empty = "kitty --class scratchpad-terminal";
        }
      ];

      keybinds = {
        # Open
        "Mod+T" = run "kitty";
        "Mod+Return" = run "kitty";
        "Mod+B" = run "zen-beta";
        "Mod+E" = run "luciole";
        "Mod+I" = run "codium";
        "Mod+X" = run "xournalpp";
        "Mod+grave" = once "scratchpad-toggle terminal";
        "Mod+Shift+F23" = run "kitty"; # the Copilot key

        # Find and control
        "Mod+Space" = shell "panel-toggle launcher";
        "Mod+A" = shell "panel-toggle control-center";
        "Mod+N" = shell "panel-toggle control-center notifications";
        "Mod+V" = shell "panel-toggle clipboard";
        "Mod+Period" = shell "panel-toggle launcher /emo";
        "Mod+slash" = once "cheatsheet-open";
        "Mod+Escape" = shell "session lock";
        "Ctrl+Alt+Delete" = shell "panel-toggle session";
        "XF86PowerOff" = (media "session lock") // {
          repeat = false;
          allow_when_inhibited = true;
        };

        # Capture
        "Print" = shell "screenshot-region";
        "Mod+Shift+S" = shell "screenshot-region";
        "Shift+Print" = shell "screenshot-fullscreen all";
        "Mod+Shift+R" = run "record-screen";
        "Mod+Shift+C" = shell "color-pick";

        # Windows
        "Alt+Tab" = shell "window-switcher hold";
        "Mod+Q" = once "window-close";
        "Mod+F" = once "window-toggle-maximize";
        "Mod+Shift+F" = once "window-toggle-fullscreen";
        "Mod+G" = once "window-toggle-floating";
        "Mod+P" = once "window-toggle-pinned";
        "Mod+C" = once "window-center";
        "Mod+M" = once "scratchpad-toggle stash";
        "Mod+Shift+M" = once "window-toggle-scratchpad stash";
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+D" = once "workspace-set-layout toggle dwindle stacking";
        "Mod+S" = once "layout-toggle-split";

        # Workspaces
        "Mod+Tab" = once "workspace-focus-last";
        "Mod+O" = once "overview-toggle";
        "Mod+Shift+O" = once "workspace-move-to-output-next";
        "Mod+WheelUp" = scroll "workspace-previous";
        "Mod+WheelDown" = scroll "workspace-next";
        "Mod+Alt+M" = run "mirror-laptop";

        "XF86AudioRaiseVolume" = media "volume-up";
        "XF86AudioLowerVolume" = media "volume-down";
        "XF86AudioMute" = media "volume-mute" // {
          repeat = false;
        };
        "XF86AudioMicMute" = media "mic-mute" // {
          repeat = false;
        };
        "XF86AudioPlay" = media "media toggle" // {
          repeat = false;
        };
        "XF86AudioNext" = media "media next";
        "XF86AudioPrev" = media "media previous";
        "XF86MonBrightnessUp" = media "brightness-up";
        "XF86MonBrightnessDown" = media "brightness-down";

        # Umbriel's own shortcuts for layouts that are not used here.
        "Mod+W" = "unbind";
        "Mod+Comma" = "unbind";
      }
      # At the edge of the screen both carry on to the next one.
      // arrows (
        key: to: {
          "Mod+${key}" = "window-focus-or-output-${to}";
          "Mod+Shift+${key}" = "window-move-or-output-${to}";
        }
      )
      // arrows (
        key: to: {
          "Mod+Ctrl+${key}" =
            {
              left = "window-modify-primary-extent -0.05";
              right = "window-modify-primary-extent +0.05";
              up = "window-modify-secondary-extent -0.05";
              down = "window-modify-secondary-extent +0.05";
            }
            .${to};
        }
      )
      # The same number is the same workspace on every screen.
      // numbers (n: {
        "Mod+${n}" = "workspace-switch ${n} --create";
        "Mod+Shift+${n}" = "window-move-to-workspace ${n} --create";
      });

      window_rule = [
        {
          match.is_floating = false;
          shadow = false;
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
          match.app_id = "^scratchpad-terminal$";
          default_scratchpad = "terminal";
          default_focused = true;
          default_floating_size_px = {
            width = 1000;
            height = 620;
          };
        }
        # Small tools float instead of taking half the screen.
        {
          match.app_id = "^(org\\.gnome\\.Calculator|gnome-calculator)$";
          default_floating = true;
        }
        {
          match.app_id = "^(OpenTabletDriver|opentabletdriver|nwg-displays|org\\.gnome\\.seahorse|org\\.kde\\.kdeconnect)";
          default_floating = true;
          default_floating_size_px = {
            width = 960;
            height = 640;
          };
        }
        {
          match.app_id = "^dev\\.noctalia\\.Noctalia$";
          default_floating = true;
          default_floating_size_px = {
            width = 1020;
            height = 860;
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
          default_pinned = true;
          default_focused = false;
          default_position = {
            x = 20;
            y = 20;
            anchor = "bottom_right";
          };
        }
        # Steam's own notifications.
        {
          match.title = "^notificationtoasts_.+_desktop";
          default_focused = false;
          default_pinned = true;
          default_position = {
            x = 0;
            y = 0;
            anchor = "bottom_right";
          };
        }
      ];
    };
  };
}
