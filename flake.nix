{
  description = "NixOS desktop and standalone Linux home configuration";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Heroic + Legendary from the last 26.05 revision that loaded the Epic
    # library; 26.11's Heroic 2.22.4 / Legendary 0.21.1 reports "Cannot get
    # game info". Pinned by revision so `nix flake update` leaves it alone.
    nixpkgs-heroic.url = "github:NixOS/nixpkgs/f1e5c356f35d07e7b71a6b5e6c9338e0b029e0c0";
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    # Release branch contains kernels already built and published to the cache.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Keep the cache branch and independent nixpkgs pin to match cached builds.
    # Cache settings live in system/nix.nix.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    # Stable Nixpkgs does not yet ship the greeter module; use upstream.
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      # Reuse Noctalia's pinned unstable package set rather than adding another.
      inputs.nixpkgs.follows = "noctalia/nixpkgs";
    };
    # Track upstream; flake.lock records the validated compositor and portal revisions.
    umbriel.url = "github:noctalia-dev/umbriel";
    # Noctalia's native file manager; reuse Noctalia's pinned unstable package set.
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "noctalia/nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      profile = import ./nixos/profile.nix;
      isLaptop = profile.hardwareProfile == "asus-tuf-a14";
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forSystems = nixpkgs.lib.genAttrs systems;
      packages = forSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config = import ./nixos/package-policy.nix;
          };
          nixosApply = pkgs.writeShellApplication {
            name = "nixos-apply";
            runtimeInputs = [
              pkgs.gitMinimal
              pkgs.coreutils
              pkgs.util-linux
              pkgs.jq
            ];
            text = builtins.readFile ./scripts/apply.sh;
          };
          apply = pkgs.writeShellApplication {
            name = "config-apply";
            text = ''
              if [[ -e /etc/NIXOS ]]; then
                ${
                  if system == "x86_64-linux" then
                    "exec ${nixosApply}/bin/nixos-apply \"$@\""
                  else
                    "echo 'The full NixOS desktop supports x86_64-linux only.' >&2; exit 1"
                }
              fi
              exec nix --extra-experimental-features 'nix-command flakes' run \
                --no-write-lock-file path:${./non-nixos} -- "$@"
            '';
          };
          # Refresh nixos/pkgs/cachyos-eac.json to CachyOS's current signed EAC
          # kernel and its paired NVIDIA driver. Run from the repository root.
          eacUpdate = pkgs.writeShellApplication {
            name = "eac-update";
            runtimeInputs = [
              pkgs.python3
              pkgs.zstd
              pkgs.nix
            ];
            text = ''
              [[ -f nixos/scripts/eac-update.py ]] || { echo 'eac-update: run from the config repository root' >&2; exit 1; }
              exec python3 -I nixos/scripts/eac-update.py "$@"
            '';
          };
        in
        {
          default = apply;
        }
        // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
          nixos-apply = nixosApply;
          eac-update = eacUpdate;
        }
      );
    in
    {
      lib.deployment = profile;
      inherit packages;
      apps = forSystems (system: {
        default = {
          type = "app";
          program = "${packages.${system}.default}/bin/config-apply";
          meta.description = "Apply the NixOS desktop or standalone Linux home configuration";
        };
      });
      formatter = forSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
      nixosConfigurations.${profile.hostName} = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs profile isLaptop;
        };
        modules = [
          ./nixos/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
    };
}
