# Nix itself, `build`, `up`, Flatpaks and the weekly update.
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  commands = import ./commands.nix { inherit pkgs; };
  quiet = {
    Nice = 19;
    IOSchedulingClass = "idle";
  };
  # GitHub tests new versions every Friday and moves main's version files forward.
  # Take exactly that; changes you merge yourself wait until you run `build`.
  newVersions = pkgs.writeShellApplication {
    name = "new-versions";
    runtimeInputs = [ pkgs.gitMinimal ];
    text = ''
      versions=(flake.lock nixos/eac/pins.json)
      cd ~/config
      git fetch --quiet origin main
      [[ "$(git branch --show-current)" == main ]]
      if git merge-base --is-ancestor origin/main HEAD; then exit 1; fi
      git diff --quiet HEAD origin/main -- . "''${versions[@]/#/:!}"
      git restore --staged --worktree -- "''${versions[@]}"
      git merge --quiet --ff-only origin/main
    '';
  };
in
{
  imports = [
    inputs.nix-flatpak.nixosModules.nix-flatpak
    inputs.nix-index-database.nixosModules.nix-index
  ];

  environment.systemPackages = [
    commands.build
    commands.up
  ];
  hm.xdg.desktopEntries.update = {
    name = "Update System";
    comment = "Get new versions of everything and apply them";
    icon = "system-software-update";
    exec = "kitty --hold --title \"Update System\" up";
    categories = [ "System" ];
  };

  # On the charger, without getting in the way, and used from the next start on.
  system.autoUpgrade = {
    enable = true;
    flake = "path:/home/oad/config#nixos";
    upgrade = false;
    operation = "boot";
    dates = "*-*-* 00/3:20";
    randomizedDelaySec = "10min";
  };
  systemd.services.nixos-upgrade = {
    unitConfig.ConditionACPower = true;
    serviceConfig = quiet // {
      ExecCondition = "${lib.getExe' pkgs.util-linux "runuser"} -l oad -c ${lib.getExe newVersions}";
    };
  };

  # Declared Flatpaks are installed; others that you installed stay.
  services.flatpak = {
    enable = true;
    uninstallUnmanaged = false;
    update.onActivation = false;
  };

  nix = {
    channel.enable = false;
    registry.nixpkgs.flake = inputs.nixpkgs;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    daemonCPUSchedPolicy = "batch";
    daemonIOSchedPriority = 6;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      warn-dirty = false;
      # What this laptop can build beside other work.
      max-jobs = 2;
      cores = 4;
      # Clean up when the disk gets full during a build.
      min-free = 1024 * 1024 * 1024;
      max-free = 5 * 1024 * 1024 * 1024;
      # Give up on a dead cache quickly.
      connect-timeout = 5;
      download-attempts = 2;
      stalled-download-timeout = 60;
      fallback = true;
      download-buffer-size = 256 * 1024 * 1024;
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://cache.lantian.pub/lantian"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
    optimise.automatic = true;
  };
  systemd.services.nix-gc.serviceConfig = quiet;
  systemd.services.nix-optimise = {
    serviceConfig = quiet;
    unitConfig.ConditionACPower = true;
  };
  documentation.nixos.enable = false;

  # A missing command tells which package has it; `, name` runs it once.
  programs.command-not-found.enable = false;
  programs.nix-index-database.comma.enable = true;
}
