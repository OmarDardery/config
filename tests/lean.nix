# Regression checks for the failed desktop activation and retired wrappers.
{ flake }:
let
  os = flake.nixosConfigurations.${flake.lib.deployment.hostName}.config;
  home = os.home-manager.users.${flake.lib.deployment.username};
in
assert !(os.systemd.user.services ? desktop-config);
assert !(os.systemd.user.services ? flatpak-font-cache);
assert os.systemd.services ? flatpak-managed-install;
assert os.services.flatpak.enable;
assert !os.services.flatpak.uninstallUnmanaged;
assert builtins.all (id: builtins.elem id (map (p: p.appId) os.services.flatpak.packages)) [
  "com.discordapp.Discord"
];
assert !(builtins.elem "app.zen_browser.zen" (map (p: p.appId) os.services.flatpak.packages));
assert !(builtins.elem "com.epicgames.launcher" (map (p: p.appId) os.services.flatpak.packages));
assert !(flake.inputs ? epic-games-launcher);
assert builtins.elem "heroic" (map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages);
assert
  !(builtins.elem "discord" (map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages));
assert !(os.services.scx-loader.enable or false);
assert os.services.displayManager.noctalia-greeter.enable;
assert os.services.displayManager.noctalia-greeter.settings.session.default == "umbriel";
assert
  os.services.displayManager.noctalia-greeter.settings.user.default == flake.lib.deployment.username;
assert os.services.displayManager.noctalia-greeter.settings.appearance.wallpaper.blur == 0.0;
assert os.services.displayManager.noctalia-greeter.settings.appearance.wallpaper.tint == 0.0;
assert
  os.services.displayManager.noctalia-greeter.settings.appearance.wallpaper.fill_color == "#0a0a0a";
assert !(os.services.displayManager.noctalia-greeter.settings.appearance ? scheme);
assert !(os.services.displayManager.noctalia-greeter.settings.appearance ? palette);
assert !(os.services.displayManager.noctalia-greeter.settings.appearance.wallpaper ? path);
assert os.services.displayManager.defaultSession == "umbriel";
assert os.services.greetd.enable;
assert os.services.accounts-daemon.enable;
assert os.security.pam.services.greetd.enableGnomeKeyring;
assert
  os.services.displayManager.noctalia-greeter.passwordless-sync-users
  == [ flake.lib.deployment.username ];
assert flake.inputs ? noctalia-greeter;
assert flake.inputs ? nix-cachyos-kernel;
assert flake.inputs.nixpkgs.lib.hasPrefix "linux-cachyos" (
  flake.inputs.nixpkgs.lib.getName os.boot.kernelPackages.kernel
);
assert os.programs.steam.enable;
assert os.services.tailscale.enable;
assert (os.services.restic.backups ? home) == (flake.lib.deployment.storageUUID != null);
assert (os.fileSystems ? "/mnt/storage") == (flake.lib.deployment.storageUUID != null);
assert !os.services.printing.enable;
assert !os.virtualisation.docker.enable && !os.virtualisation.virtualbox.host.enable;
assert !os.services.ipp-usb.enable && !os.hardware.sane.enable && !os.services.avahi.enable;
assert !(builtins.elem "nmap" (map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages));
# Development tools belong in each project's shell.nix.
assert builtins.all (
  p:
  !(builtins.elem (flake.inputs.nixpkgs.lib.getName p) [
    "winboat"
    "platformio"
    "platformio-core"
    "neovim"
    "zed-editor"
    "gh"
    "lazygit"
    "delta"
    "git-lfs"
    "nixd"
  ])
) (os.environment.systemPackages ++ home.home.packages);
assert builtins.any (
  p: flake.inputs.nixpkgs.lib.hasInfix "platformio-" (toString p)
) os.services.udev.packages;
assert builtins.elem "pdfarranger" (
  map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages
);
assert os.workstation.engineering.enable && os.workstation.diagnostics.enable;
assert os.programs.gamemode.enable;
assert
  flake.lib.deployment.hardwareProfile != "generic" || !os.hardware.nvidia.prime.offload.enable;
assert home.programs.umbriel.settings.layout.mode == "stacking";
assert
  flake.lib.deployment.hardwareProfile != "asus-tuf-a14"
  || (os.hardware.nvidia.powerManagement.finegrained && os.systemd.user.services ? power-policy);
assert home.programs.umbriel.settings.input.focus.follows_mouse == "off";
assert
  home.programs.umbriel.settings.keybinds."Ctrl+Alt+Delete".action
  == "spawn noctalia msg panel-toggle session";
assert os.programs.luciole.enable && os.programs.kdeconnect.enable;
assert os.services.gvfs.enable && os.services.udisks2.enable;
assert os.services.pipewire.enable && os.services.gnome.gnome-keyring.enable;
assert home.programs.umbriel.settings.layout.stacking.drop_zones;
assert home.programs.umbriel.settings.layout.stacking.drop_zone_actions.top == "maximize";
assert !home.programs.umbriel.settings.animation.layers.enabled;
assert
  home.programs.umbriel.settings.keybinds.Print.action == "spawn noctalia msg screenshot-region";
assert
  home.programs.umbriel.settings.keybinds."Shift+Print".action
  == "spawn noctalia msg screenshot-fullscreen all";
assert home.programs.umbriel.settings.appearance.title_bar.mode == "on";
assert home.programs.umbriel.settings.appearance.title_bar.button_position == "right";
assert !home.services.kdeconnect.indicator;
assert !builtins.elem "claude-code" (map flake.inputs.nixpkgs.lib.getName home.home.packages);
assert !home.programs.noctalia.settings.desktop_widgets.enabled;
assert home.programs.noctalia.settings.shell.launcher.app_grid;
assert builtins.length home.programs.umbriel.settings.include.optional.files == 1;
assert home.programs.umbriel.settings.hot_corners.top_left.action == "overview-toggle spread";
assert
  home.programs.umbriel.settings.keybinds."Mod+D".action
  == "workspace-set-layout toggle scrolling stacking";
assert home.programs.noctalia.settings.shell.greeter_sync.auto_sync;
assert home.programs.vscodium.enable;
assert
  map (e: e.vscodeExtUniqueId) home.programs.vscodium.profiles.default.extensions == [
    "anthropic.claude-code"
    "Google.google-antigravity"
    "local.noctalia-theme"
    "mkhl.direnv"
  ];
assert !home.programs.noctalia.systemd.enable;
assert
  home.programs.noctalia.settings.plugins.enabled == [
    "amancode22/global-menu"
    "piero-93/battery-power-management"
    "noctalia/screen_recorder"
    "lfdominguez/claude-sessions"
  ];
# Plugin code comes from the Nix store and never updates itself.
assert home.programs.noctalia.settings.plugins.auto_update == "none";
assert map (s: s.kind) home.programs.noctalia.settings.plugins.source == [ "path" ];
# Weekly update: AC power only, survives the switch it performs, and gets this
# machine's generated files from the last rebuild rather than the home folder.
assert os.workstation.catchUp.enable;
assert os.systemd.services.config-catch-up.unitConfig.ConditionACPower;
assert !os.systemd.services.config-catch-up.restartIfChanged;
assert os.environment.etc ? "config-catch-up/hardware-configuration.nix";
assert !os.system.autoUpgrade.enable;
assert os.systemd.services.nix-optimise.unitConfig.ConditionACPower;
# Zen: four spaces with public pages only, and Duet in its own profile that
# nothing starts before its scratchpad is first opened.
assert
  let
    zen = home.programs.zen-browser;
    pinned = builtins.concatMap (space: map (p: p.url) (builtins.attrValues space.pins)) (
      builtins.attrValues zen.profiles.default.spaces
    );
  in
  builtins.attrNames zen.profiles.default.spaces == [
    "Build"
    "Fun"
    "Homelab"
    "Uni"
  ]
  && builtins.length pinned == 5
  && builtins.all (url: builtins.match "https://[a-z.]+/" url != null) pinned
  && zen.policies.ExtensionSettings ? "uBlock0@raymondhill.net"
  && zen.profiles.duet.settings."browser.startup.homepage" == "https://claude.ai/messages"
  && home.xdg.mimeApps.defaultApplications."x-scheme-handler/https" == [ "zen-beta.desktop" ];
assert builtins.any (
  s: s.name == "duet" && s.spawn_when_empty == "zen-beta --no-remote -P duet --name duet"
) home.programs.umbriel.settings.scratchpad;
assert home.programs.umbriel.settings.general.autostart == [ "noctalia" ];
# One declared palette, and nothing translucent or blurred.
assert home.programs.noctalia.settings.theme.source == "custom";
assert
  home.programs.noctalia.customPalettes ? ${home.programs.noctalia.settings.theme.custom_palette};
assert home.programs.noctalia.settings.wallpaper.default.path == "color:#0a0a0a";
assert home.programs.noctalia.settings.shell.panel.transparency_mode == "solid";
assert home.programs.noctalia.settings.bar.default.background_opacity == 1.0;
assert !home.programs.noctalia.settings.bar.default.compositor_blur;
assert home.programs.noctalia.settings.lockscreen.blur_intensity == 0.0;
assert !home.programs.umbriel.settings.appearance.blur.enabled;
assert !home.programs.umbriel.settings.overview.background_blur;
assert !home.programs.umbriel.settings.animation.scratchpad.blur;
assert !(home.programs.umbriel.settings ? layer_rule);
assert builtins.all (r: !(r ? blur)) home.programs.umbriel.settings.window_rule;
assert home.programs.luciole.settings.browser.background_opacity == 1.0;
assert os.programs.gpu-screen-recorder.enable;
assert !(home.programs.noctalia.settings.dock.enabled or false);
assert builtins.elem "taskbar" home.programs.noctalia.settings.bar.default.center;
assert home.gtk.theme.name == "adw-gtk3-dark";
assert home.programs.noctalia.settings.bar.default.position == "top";
assert builtins.all (t: builtins.elem t home.programs.noctalia.settings.theme.templates.builtin_ids)
  [
    "gtk3"
    "gtk4"
    "kcolorscheme"
    "btop"
    "luciole"
  ];
assert
  builtins.attrNames home.programs.noctalia.settings.theme.templates.user == [
    "kitty"
    "umbriel"
    "vscodium"
    "zen-chrome"
    "zen-content"
  ];
assert !(home.programs.noctalia.settings.widget ? smart_taskbar);
assert !(home.home.file ? ".local/bin/desktop-apply");
assert !(home.home.activation ? mutableVSCodium);
assert !(home.home.activation ? mutableLazyVim);
assert !(home.home.activation ? kittyDeclarativeConfig);
assert !(flake.inputs ? millennium);
assert !(flake ? devShells) && !(flake ? templates);
assert os.security.wrappers.dumpcap.group == "wireshark";
assert os.security.wrappers.dumpcap.capabilities == "cap_net_raw,cap_net_admin+eip";
assert !os.programs.wireshark.usbmon.enable;
assert os.programs.wireshark.package.pname == "wireshark-qt";
assert builtins.elem "wireshark" os.users.users.${flake.lib.deployment.username}.extraGroups;
assert builtins.all (
  p: flake.inputs.nixpkgs.lib.getName p != "logisim-evolution"
) os.environment.systemPackages;
assert home.home.shellAliases.up == "config-apply --update";
assert home.home.shellAliases.build == "config-apply";
assert !(home.home.shellAliases ? rebuild) && !(home.home.shellAliases ? nbuild);
assert !(home.home.shellAliases ? update);
assert !(flake.packages.x86_64-linux ? update);
assert !(flake.apps.x86_64-linux ? update);
assert home.programs.zsh.enable && home.programs.direnv.enableZshIntegration;
assert flake.inputs.nixpkgs.lib.hasInfix "up-line-or-beginning-search"
  home.programs.zsh.initContent;
assert flake.inputs.nixpkgs.lib.hasInfix "fzf-tab.plugin.zsh" home.programs.zsh.initContent;
assert flake.inputs.nixpkgs.lib.hasInfix "magic-space" home.programs.zsh.initContent;
assert flake.inputs.nixpkgs.lib.hasInfix "HIST_IGNORE_SPACE" home.programs.zsh.initContent;
assert flake.inputs.nixpkgs.lib.hasInfix "alias failed=" home.programs.zsh.initContent;
assert
  home.programs.zsh.autosuggestion.strategy == [
    "history"
    "completion"
  ];
assert os.services.fstrim.enable;
assert os.boot.tmp.cleanOnBoot;
assert os.services.pipewire.alsa.support32Bit;
assert !os.documentation.nixos.enable;
assert !os.nix.channel.enable;
assert !home.programs.eza.enableZshIntegration;
assert home.programs.luciole.enable && home.programs.luciole.settings.browser.view_mode == "miller";
assert home.home.pointerCursor.name == "macOS";
assert os.services.displayManager.noctalia-greeter.settings.cursor.theme == "macOS";
assert home.gtk.iconTheme.name == "WhiteSur-dark";
assert builtins.head os.fonts.fontconfig.defaultFonts.sansSerif == "Inter";
assert home.programs.noctalia.settings.nightlight.enabled;
assert home.programs.umbriel.settings.keybinds."Mod+F".action == "window-toggle-maximize";
assert home.programs.umbriel.settings.input.tablet.map_to_focused_output;
assert home.programs.noctalia.settings.bar.default.widget_spacing >= 8;
assert home.programs.btop.settings.color_theme == "noctalia";
assert builtins.all (
  p:
  let
    n = flake.inputs.nixpkgs.lib.getName p;
  in
  n != "rnote" && n != "krita"
) os.environment.systemPackages;
assert os.systemd.oomd.enable && os.systemd.oomd.enableUserSlices;
assert os.boot.kernel.sysctl."net.ipv4.tcp_congestion_control" == "bbr";
assert !os.networking.networkmanager.wifi.powersave;
assert os.services.resolved.enable;
assert home.xdg.configFile ? "mpv/mpv.conf";
assert
  flake.lib.deployment.hardwareProfile != "asus-tuf-a14"
  || (
    let
      otd = builtins.fromJSON home.xdg.configFile."OpenTabletDriver/settings.json".text;
      names = map (p: p.Tablet) otd.Profiles;
    in
    builtins.elem "amd_pstate=active" os.boot.kernelParams
    && os.environment.sessionVariables.LIBVA_DRIVER_NAME == "radeonsi"
    && home.xdg.configFile ? "OpenTabletDriver/settings.json"
    && home.home.activation ? configureXournalpp
    && builtins.all (n: builtins.elem n names) [
      "XP-Pen Deco mini7"
      "XP-Pen Deco mini7 V2"
      "XP-Pen Deco mini7W V2"
    ]
    && builtins.all (
      p:
      p.AbsoluteModeSettings.Display.Width == 1600
      && p.AbsoluteModeSettings.Display.Height == 1000
      && builtins.length p.Bindings.PenButtons == 2
      && builtins.length p.Bindings.AuxButtons == 8
      &&
        (builtins.head p.Bindings.PenButtons).Path
        == "OpenTabletDriver.Desktop.Binding.LinuxArtistMode.LinuxArtistModeButtonBinding"
    ) otd.Profiles
  );
assert
  home.programs.kitty.settings.shell
  == "${os.users.users.${flake.lib.deployment.username}.shell}/bin/zsh -l";
assert os.workstation.eac.enable;
assert os.specialisation ? eac;
assert
  let
    eac = os.specialisation.eac.configuration;
    sysNames = map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages;
  in
  flake.inputs.nixpkgs.lib.hasPrefix "linux-cachyos-eac" (
    flake.inputs.nixpkgs.lib.getName eac.boot.kernelPackages.kernel
  )
  && builtins.all (p: builtins.elem p eac.boot.kernelParams) [
    "lockdown=integrity"
    "lsm=landlock,lockdown,yama,integrity,bpf"
    "iommu.passthrough=0"
    "intel_iommu=on"
    "amd_iommu=on"
    "module.sig_enforce=1"
    "sysctl.kernel.kexec_load_disabled=1"
  ]
  && !eac.hardware.xpadneo.enable
  && os.environment.etc ? "cachyos-eac/cachyos-eac-ca.crt"
  && os.environment.etc ? "cachyos-eac/cachyos-eac-ca.der"
  && builtins.all (n: builtins.elem n sysNames) [
    "eac-status"
    "boot-once"
    "eac-enroll-ca"
  ]
  && os.workstation.eac.defaultBoot
  && (
    flake.lib.deployment.hardwareProfile != "asus-tuf-a14"
    || (
      os.hardware.nvidia.package.version
      == (builtins.fromJSON (builtins.readFile ../nixos/pkgs/cachyos-eac.json)).nvidia.version
      && eac.hardware.nvidia.package.open.pname == "linux-cachyos-eac-nvidia-open"
      && eac.hardware.nvidia.package.open.version == os.hardware.nvidia.package.version
    )
  );

{
  system = os.system.build.toplevel.drvPath;
  home = home.home.activationPackage.drvPath;
}
