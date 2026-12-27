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
    (pkgs.writeShellScriptBin "config-apply" ''
      exec ${
        inputs.self.packages.${profile.system}.nixos-apply
      }/bin/nixos-apply --repo-dir ${directory} --host ${lib.escapeShellArg profile.hostName} "$@"
    '')
  ];
  home.shellAliases = {
    # Two apply commands: build applies the checkout as locked; up also
    # updates flake inputs first.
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
