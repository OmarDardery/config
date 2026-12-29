{ self, pkgs }:
let
  inherit (pkgs) lib;
  laptop = self.nixosConfigurations.nixos;
  os = laptop.config;
  home = os.home-manager.users.oad;
  file = name: home.xdg.configFile.${name}.source;
in
{
  # Each generated file is accepted by the program that reads it.
  configs = pkgs.runCommand "configs" { nativeBuildInputs = [ pkgs.jq ]; } ''
    export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR
    ${lib.getExe os.programs.umbriel.package} config validate -c ${file "umbriel/config.toml"}
    ${lib.getExe self.inputs.noctalia.packages.x86_64-linux.default} config validate ${file "noctalia/config.toml"}
    ${lib.getExe os.programs.luciole.package} config validate ${file "luciole/config.toml"}
    ${lib.getExe pkgs.zsh} -n ${../nixos/apps/terminal.zsh}
    jq -e '.Profiles | length == 3' ${file "OpenTabletDriver/settings.json"}
    ${lib.getExe self.inputs.noctalia.packages.x86_64-linux.default} plugins lint ${(lib.head home.programs.noctalia.settings.plugins.source).location}/phone-connect
    # Built only if nftables accepts the firewall.
    test -e ${os.systemd.units."nftables.service".unit}
    # Every color was filled in.
    ! grep -r '{{' ${dirOf home.xdg.configFile.kdeglobals.source}
    touch $out
  '';

  # The home folder for homes.sh, without the apps and without dconf, which needs a session.
  home =
    (laptop.extendModules {
      modules = [
        {
          hm.home.packages = lib.mkForce [ ];
          hm.dconf.enable = lib.mkForce false;
        }
      ];
    }).config.home-manager.users.oad.home.activationPackage;
}
