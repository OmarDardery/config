# build  applies this checkout with the versions it names.
# up     moves every version forward, then builds.
{ pkgs }:
rec {
  build = pkgs.writeShellApplication {
    name = "build";
    runtimeInputs = [ pkgs.nh ];
    text = ''
      # On Fortnite's kernel, stay on it.
      [[ $(uname -r) != *-cachyos-eac ]] || set -- --specialisation eac "$@"
      exec nh os switch "path:$HOME/config" --hostname nixos "$@"
    '';
  };

  # Fortnite's kernel is signed by CachyOS, which keeps only the latest one online.
  eac-update = pkgs.writeShellApplication {
    name = "eac-update";
    runtimeInputs = [
      pkgs.nix
      pkgs.python3
      pkgs.zstd
    ];
    text = "python3 -I nixos/eac/update.py";
  };

  up = pkgs.writeShellApplication {
    name = "up";
    runtimeInputs = [ pkgs.nix ];
    text = ''
      cd ~/config
      nix flake update --flake "path:$PWD"
      ${pkgs.lib.getExe eac-update} || echo "CachyOS did not answer; its kernel stays as it is." >&2
      ${pkgs.lib.getExe build}
      flatpak update --assumeyes
    '';
  };
}
