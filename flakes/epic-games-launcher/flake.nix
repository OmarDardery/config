{
  description = "Official Epic Games Launcher for Linux, packaged from Epic's AppImage";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "epic-games-launcher";
      };
    in
    {
      packages.${system} = rec {
        epic-games-launcher = pkgs.callPackage ./package.nix { };
        default = epic-games-launcher;
        # `nix run .#update` (from this directory) refreshes pins.json.
        update = pkgs.writeShellApplication {
          name = "epic-games-launcher-update";
          runtimeInputs = [ pkgs.python3 ];
          text = ''exec python3 -I ${./update.py} "$@"'';
        };
      };

      apps.${system}.update = {
        type = "app";
        program = nixpkgs.lib.getExe self.packages.${system}.update;
        meta.description = "Point pins.json at Epic's current Linux AppImage";
      };

      overlays.default = final: _: {
        epic-games-launcher = final.callPackage ./package.nix { };
      };

      nixosModules.default = import ./module.nix;
    };
}
