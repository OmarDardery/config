rec {
  # Single source of truth for the ASUS TUF A14 panel across Umbriel, Noctalia,
  # Steam UI scaling, HDMI mirroring and power-policy refresh switching.
  laptopMake = "BOE";
  laptopModel = "NE140QDM-NX7";
  laptopOutput = "${laptopMake} ${laptopModel} Unknown";
  laptopWidth = 2560;
  laptopHeight = 1600;
  laptopScale = 1.6;
  laptopLogicalWidth = builtins.ceil (laptopWidth / laptopScale);
  laptopLogicalHeight = builtins.ceil (laptopHeight / laptopScale);
  laptopRefreshAC = 165;
  laptopRefreshBattery = 60;
}
