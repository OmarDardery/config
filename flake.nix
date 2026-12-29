{
  description = "Omar's laptop";

  # Versions live in flake.lock: `up` moves them forward, `build` never does.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Desktop. Noctalia keeps its own Nixpkgs, or its binary cache would not match.
    umbriel.url = "github:noctalia-dev/umbriel";
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "noctalia/nixpkgs";
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "noctalia/nixpkgs";
    };

    # Apps that Nixpkgs does not have.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-plugins = {
      url = "github:noctalia-dev/community-plugins";
      flake = false;
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";

    # Kernels that are already built; following Nixpkgs would rebuild them here.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      commands = import ./nixos/system/commands.nix { inherit pkgs; };
    in
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        specialArgs = {
          inherit inputs;
          look = import ./nixos/look.nix;
        };
        modules = [ ./nixos ];
      };

      # `nix run path:.` applies this checkout, also before `build` exists.
      packages.x86_64-linux = commands // {
        default = commands.build;
      };
      formatter.x86_64-linux = pkgs.nixfmt-tree;
      checks.x86_64-linux = import ./tests { inherit self pkgs; };
    };
}
