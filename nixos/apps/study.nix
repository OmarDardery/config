# Documents, PDFs, handwritten notes and the drawing tablet.
{
  look,
  pkgs,
  ...
}:
let
  binding = path: property: value: {
    Path = "OpenTabletDriver.Desktop.Binding.${path}";
    Settings = [
      {
        Property = property;
        Value = value;
      }
    ];
    Enable = true;
  };
  tip = binding "AdaptiveBinding" "Binding";
  penButton = binding "LinuxArtistMode.LinuxArtistModeButtonBinding" "Button";
  keys = binding "MultiKeyBinding" "Keys";
  area = width: height: {
    Width = width;
    Height = height;
    X = width / 2.0;
    Y = height / 2.0;
    Rotation = 0;
  };
  # The XP-Pen Deco mini7 in each version the driver knows: name and drawing area in mm.
  tablet = name: width: {
    Tablet = name;
    OutputMode = {
      Path = "OpenTabletDriver.Desktop.Output.LinuxArtistMode";
      Settings = [ ];
      Enable = true;
    };
    Filters = [ ];
    AbsoluteModeSettings = {
      Display = area look.screen.width look.screen.height;
      Tablet = area width 111.095;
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
      TipButton = tip "Tip";
      EraserActivationThreshold = 1;
      EraserButton = tip "Eraser";
      # Xournal++ erases while you hold the first and moves the page with the second.
      PenButtons = [
        (penButton "Pen Button 1")
        (penButton "Pen Button 2")
      ];
      # The eight keys on the left edge, from the top, named as in Xournal++.
      AuxButtons = [
        (keys "Control+Z") # undo
        (keys "Control+Shift+Z") # redo
        (keys "Control+Shift+P") # pen
        (keys "Control+Shift+E") # eraser
        (keys "Control+Shift+H") # highlighter
        (keys "Control+Shift+G") # select
        (keys "Control+Equal") # zoom in
        (keys "Control+Minus") # zoom out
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
in
{
  environment.systemPackages = with pkgs; [
    libreoffice
    hunspell
    hunspellDicts.en_US
    (papers.override { supportNautilus = false; })
    pdfarranger
    xournalpp
    gnome-calculator
  ];
  # Impress picks the right screen for presentations only with GTK 3.
  environment.sessionVariables.SAL_USE_VCLPLUGIN = "gtk3";

  hardware.uinput.enable = true;
  hardware.opentabletdriver.enable = true;

  hm.xdg.configFile = {
    "OpenTabletDriver/settings.json" = {
      text = builtins.toJSON {
        Revision = pkgs.opentabletdriver.version;
        Profiles = [
          (tablet "XP-Pen Deco mini7" 177.8)
          (tablet "XP-Pen Deco mini7 V2" 177.975)
          (tablet "XP-Pen Deco mini7W V2" 177.975)
        ];
        LockUsableAreaDisplay = true;
        LockUsableAreaTablet = true;
        Tools = [ ];
      };
      onChange = "${pkgs.systemd}/bin/systemctl --user try-restart opentabletdriver.service || true";
    };

    "xournalpp/settings.xml".text = ''
      <?xml version="1.0" encoding="UTF-8"?>
      <settings>
        <data name="buttonConfig">
          <data name="eraser">
            <attribute name="tool" type="string" value="eraser"/>
            <attribute name="eraserMode" type="string" value="none"/>
          </data>
          <data name="stylus">
            <attribute name="tool" type="string" value="eraser"/>
            <attribute name="eraserMode" type="string" value="none"/>
          </data>
          <data name="stylus2">
            <attribute name="tool" type="string" value="hand"/>
          </data>
        </data>
      </settings>
    '';
  };
}
