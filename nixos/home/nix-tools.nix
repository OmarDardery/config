{
  profile,
  pkgs,
  inputs,
  isLaptop,
  lib,
  ...
}:
let
  repository = lib.escapeShellArg "path:${profile.configRepo}";
  directory = lib.escapeShellArg profile.configRepo;
in
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "config-doctor";
      runtimeInputs = with pkgs; [
        coreutils
        findutils
        gnugrep
        jq
        kmod
        procps
        systemd
        util-linux
      ];
      text = builtins.readFile ../../scripts/doctor.sh;
    })
    (pkgs.writeShellApplication {
      name = "battery-check";
      runtimeInputs = with pkgs; [
        coreutils
        findutils
        gawk
      ];
      text = builtins.readFile ../../scripts/battery-check.sh;
    })
    # What Update System in the launcher runs: main as CI tested it.
    (pkgs.writeShellApplication {
      name = "config-update";
      runtimeInputs = [ pkgs.gitMinimal ];
      text = ''
        cd ${directory}
        # build rewrites this file by itself; main has its own copy.
        git restore -- nixos/pkgs/cachyos-eac.json
        if [[ -n "$(git status --porcelain)" || "$(git branch --show-current)" != main ]]; then
          echo "$PWD has local changes or is not on main. Commit or undo them first, or run build to apply it as it is." >&2
          exit 1
        fi
        git pull --ff-only
        exec config-apply
      '';
    })
    (pkgs.writeShellScriptBin "config-apply" ''
      exec ${
        inputs.self.packages.${profile.system}.nixos-apply
      }/bin/nixos-apply --repo-dir ${directory} --host ${lib.escapeShellArg profile.hostName} "$@"
    '')
  ];
  home.shellAliases = {
    # build applies the checkout as locked; up also updates flake inputs first,
    # which changes flake.lock and pauses the weekly update until you commit it.
    build = "config-apply";
    up = "config-apply --update";
    neval = "nix flake check ${repository} --no-build --no-write-lock-file";
    nfmt = "(cd ${directory} && nix fmt --no-write-lock-file)";
    cnf = "codium ${directory}";
    # Start a project: copies shell.nix and .envrc into the current folder.
    newshell = "cp --update=none ${directory}/templates/project/{shell.nix,.envrc} . && direnv allow";
    cconf = "cd ${directory}";
  }
  // lib.optionalAttrs isLaptop { lc = "cd /mnt/storage/Coding"; };
}
