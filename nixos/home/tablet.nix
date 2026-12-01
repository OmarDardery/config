{
  config,
  lib,
  pkgs,
  isLaptop,
  ...
}:
let
  display = import ../lib/display.nix;

  binding = path: property: value: {
    Path = path;
    Settings = [
      {
        Property = property;
        Value = value;
      }
    ];
    Enable = true;
  };

  adaptive = binding "OpenTabletDriver.Desktop.Binding.AdaptiveBinding" "Binding";
  penButton = binding "OpenTabletDriver.Desktop.Binding.LinuxArtistMode.LinuxArtistModeButtonBinding" "Button";
  multiKey = binding "OpenTabletDriver.Desktop.Binding.MultiKeyBinding" "Keys";

  # OpenTabletDriver v0.6.8.1 requires AbsoluteModeSettings.Display to be
  # populated (otherwise SetAbsoluteModeSettings throws NullReferenceException
  # and falls back to blank defaults with unbound express keys).
  mkDecoMini7Profile =
    {
      name,
      width,
      height,
    }:
    {
      Tablet = name;
      OutputMode = {
        Path = "OpenTabletDriver.Desktop.Output.LinuxArtistMode";
        Settings = [ ];
        Enable = true;
      };
      Filters = [ ];
      AbsoluteModeSettings = {
        Display = {
          Width = display.laptopLogicalWidth;
          Height = display.laptopLogicalHeight;
          X = display.laptopLogicalWidth / 2.0;
          Y = display.laptopLogicalHeight / 2.0;
          Rotation = 0;
        };
        Tablet = {
          Width = width;
          Height = height;
          X = width / 2.0;
          Y = height / 2.0;
          Rotation = 0;
        };
        EnableClipping = true;
        EnableAreaLimiting = false;
        LockAspectRatio = true;
      };
      RelativeModeSettings = {
        XSensitivity = 10;
        YSensitivity = 10;
        RelativeRotation = 0;
        RelativeResetDelay = "00:00:00.1000000";
      };
      Bindings = {
        TipActivationThreshold = 1;
        TipButton = adaptive "Tip";
        EraserActivationThreshold = 1;
        EraserButton = adaptive "Eraser";
        # Emit native Linux evdev stylus codes in natural order:
        #   Pen Button 1 -> BTN_STYLUS  (Xournal++ Stylus 1 = Eraser; Right-click in non-tablet apps)
        #   Pen Button 2 -> BTN_STYLUS2 (Xournal++ Stylus 2 = Hand/Pan; Middle-click in non-tablet apps)
        PenButtons = [
          (penButton "Pen Button 1")
          (penButton "Pen Button 2")
        ];
        # 8 express keys along the left edge of the XP-Pen Deco mini7 (K1-K8),
        # tuned for Xournal++ note-taking and universal undo/redo/zoom.
        AuxButtons = [
          (multiKey "Control+Z") # K1: Undo
          (multiKey "Control+Shift+Z") # K2: Redo
          (multiKey "Control+Shift+P") # K3: Pen (Xournal++)
          (multiKey "Control+Shift+E") # K4: Eraser toggle (Xournal++)
          (multiKey "Control+Shift+H") # K5: Highlighter (Xournal++)
          (multiKey "Control+Shift+G") # K6: Select Region / Lasso (Xournal++)
          (multiKey "Control+Equal") # K7: Zoom In
          (multiKey "Control+Minus") # K8: Zoom Out
        ];
        MouseButtons = [ ];
        MouseScrollUp = null;
        MouseScrollDown = null;
        WheelBindings = [ ];
        DisablePressure = false;
        DisableTilt = false;
        DisableRotation = false;
        EnableDragBindings = false;
      };
    };

  # Cover all three Deco mini7 hardware revisions shipped in OpenTabletDriver.
  tabletSettings = {
    Revision = "0.6.8.1";
    Profiles = map mkDecoMini7Profile [
      {
        name = "XP-Pen Deco mini7";
        width = 177.8;
        height = 111.095;
      }
      {
        name = "XP-Pen Deco mini7 V2";
        width = 177.975;
        height = 111.095;
      }
      {
        name = "XP-Pen Deco mini7W V2";
        width = 177.975;
        height = 111.095;
      }
    ];
    LockUsableAreaDisplay = true;
    LockUsableAreaTablet = true;
    Tools = [ ];
  };
in
lib.mkIf isLaptop {
  xdg.configFile."OpenTabletDriver/settings.json" = {
    text = builtins.toJSON tabletSettings;
    onChange = "${pkgs.systemd}/bin/systemctl --user try-restart opentabletdriver.service || true";
  };

  # Xournal++ defaults both stylus barrel buttons to "none". Seed stylus ->
  # eraser (hold to erase) and stylus2 -> hand (hold to pan) when unset while
  # keeping settings.xml writable for GUI preferences.
  home.activation.configureXournalpp = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.python3}/bin/python3 ${../scripts/xournalpp-tablet-buttons.py} \
      "${config.xdg.configHome}/xournalpp/settings.xml"
  '';
}
