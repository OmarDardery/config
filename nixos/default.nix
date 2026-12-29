# The laptop: what is on it, who uses it, and the two files that describe the disk.
# Every file below holds both sides of its subject: system options, and `hm` for
# what belongs in the home folder.
{ inputs, lib, ... }:
let
  # Written once by the installer, for this machine only. Never guessed.
  required =
    file: how:
    if builtins.pathExists file then
      file
    else
      throw ''

        nixos/${baseNameOf file} is missing: it says which disk to start from, so nothing was built.
        ${how}
        If the file is there, build with `path:` (as `build` does) or commit it.
      '';
  hardware = required ./hardware-configuration.nix ''
    Write it on the laptop, then commit it:
      nixos-generate-config --show-hardware-config > ~/config/nixos/hardware-configuration.nix'';
  installed = lib.importJSON (
    required ./local-system.json ''
      It keeps the boot loader and the release this laptop was installed with. For example:
        {"stateVersion": "<system.stateVersion of the installed system>",
         "bootLoader": {"systemd-boot": {"enable": true}, "efi": {"canTouchEfiVariables": true}}}''
  );
in
{
  imports = [
    hardware
    inputs.home-manager.nixosModules.home-manager
    (lib.mkAliasOptionModule [ "hm" ] [ "home-manager" "users" "oad" ])

    ./apps/browser.nix # Zen
    ./apps/study.nix # LibreOffice, PDFs, Xournal++, drawing tablet
    ./apps/code.nix # VSCodium, Claude Code, Git, shell.nix projects
    ./apps/making.nix # FreeCAD, OrcaSlicer, ESP32
    ./apps/games.nix # Steam, Heroic, ProtonPlus
    ./apps/media.nix # video, music, pictures, Discord
    ./apps/phone.nix # KDE Connect over Tailscale
    ./apps/files.nix # Luciole, archives, what opens what
    ./apps/terminal.nix # Kitty, Zsh and its tools

    ./desktop/umbriel.nix # windows, workspaces, shortcuts
    ./desktop/noctalia.nix # bar, launcher, notifications, lock screen
    ./desktop/screens.nix # projectors, wireless screens
    ./desktop/theme.nix # colors, fonts, cursor, icons
    ./desktop/session.nix # login screen, sound, portals, keyring

    ./system/laptop.nix # graphics, Bluetooth, battery limit
    ./system/kernel.nix # kernel and memory
    ./system/power.nix # speed and refresh rate follow the charger
    ./system/network.nix # Wi-Fi, Tailscale
    ./system/backups.nix # every day, to the second disk
    ./system/updates.nix # Nix, build, up, the weekly update
    ./eac # the signed kernel that Fortnite needs
  ];

  networking.hostName = "nixos";
  time.timeZone = "Africa/Cairo";
  i18n.defaultLocale = "en_US.UTF-8";
  nixpkgs.config.allowUnfree = true;

  users.users.oad = {
    isNormalUser = true;
    description = "Omar Dardery";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    # A file that is in the way of a declared one becomes <name>.bak.
    backupFileExtension = "bak";
    overwriteBackup = true;
  };

  system.stateVersion = installed.stateVersion;
  hm.home.stateVersion = installed.homeStateVersion or installed.stateVersion;
  boot.loader = installed.bootLoader;

  # The second disk: backups and projects. The laptop also starts without it.
  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-uuid/71d4d606-a6ef-42bb-b63c-8f5a8fee4b24";
    fsType = "xfs";
    options = [
      "nofail"
      "x-systemd.automount"
      "x-systemd.device-timeout=5s"
    ];
  };
}
