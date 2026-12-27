{ inputs, ... }:
let
  idleServiceConfig = {
    Nice = 19;
    IOSchedulingClass = "idle";
  };
in
{
  imports = [ inputs.nix-index-database.nixosModules.nix-index ];
  programs.command-not-found.enable = false;
  programs.nix-index-database.comma.enable = true;
  nix = {
    # Pure flake host: disable legacy channels and pin nixpkgs lookups to the
    # system's already-fetched flake so `nix shell/run/search nixpkgs#...` is instant.
    channel.enable = false;
    registry.nixpkgs.flake = inputs.nixpkgs;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

    daemonCPUSchedPolicy = "batch";
    daemonIOSchedPriority = 6;
    settings = {
      # Keep parallel native builds from exhausting this laptop's 14 GiB RAM.
      max-jobs = 2;
      cores = 4;

      # Collect unreferenced store paths when a build is running low on space.
      min-free = 1024 * 1024 * 1024;
      max-free = 5 * 1024 * 1024 * 1024;

      experimental-features = [
        "nix-command"
        "flakes"
      ];
      warn-dirty = false;
      connect-timeout = 5;
      # Give up on a failing cache after one retry (default 5, with backoffs
      # up to a minute each) and on transfers that stop sending data.
      download-attempts = 2;
      stalled-download-timeout = 60;
      fallback = true;
      # 256 MiB instead of 64 MiB: avoids "download buffer is full" stalls
      # when a slow mirror hands over large NARs.
      download-buffer-size = 256 * 1024 * 1024;

      # Independent Noctalia input pins preserve binary-cache compatibility.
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
      randomizedDelaySec = "45min";
      options = "--delete-older-than 30d";
    };
    optimise.automatic = true;
  };

  # Inherited by local builds: yield to interactive work without a CPU cap.
  systemd.services.nix-daemon.serviceConfig.Nice = 5;

  # Let interactive work take priority over scheduled store maintenance.
  systemd.services.nix-gc.serviceConfig = idleServiceConfig;
  systemd.services.nix-optimise.serviceConfig = idleServiceConfig;
  # This one reads the whole store every day: leave it for days on AC power.
  systemd.services.nix-optimise.unitConfig.ConditionACPower = true;

  # The system and integrated Home Manager share one package set and policy.
  nixpkgs.config = import ../package-policy.nix;
}
