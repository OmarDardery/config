# Optional bundles must remove their services, permissions and packages together.
{ flake }:
let
  lib = flake.inputs.nixpkgs.lib;
  base = flake.nixosConfigurations.${flake.lib.deployment.hostName};
  os =
    (base.extendModules {
      modules = [
        {
          workstation =
            lib.genAttrs
              [
                "gaming"
                "eac"
                "engineering"
                "containers"
                "virtualbox"
                "printing"
                "diagnostics"
                "tailscale"
                "backups"
                "wireshark"
              ]
              (_: {
                enable = false;
              });
        }
      ];
    }).config;
  names = map lib.getName os.environment.systemPackages;
  groups = os.users.users.${flake.lib.deployment.username}.extraGroups;
in
assert !os.programs.steam.enable && !os.programs.gamemode.enable;
assert !os.workstation.eac.enable && !(os.specialisation ? eac);
assert !(os.environment.etc ? "cachyos-eac/cachyos-eac-ca.crt");
assert !os.virtualisation.docker.enable;
assert !os.virtualisation.virtualbox.host.enable;
assert !os.services.printing.enable && !os.services.ipp-usb.enable;
assert !os.services.avahi.enable && !os.hardware.sane.enable;
assert !os.services.tailscale.enable && !os.programs.mtr.enable;
assert !os.programs.wireshark.enable && !(os.security.wrappers ? dumpcap);
assert !(os.services.restic.backups ? home);
assert !(os.systemd.services ? restic-home-password);
assert !(os.systemd.services ? tailscaled);
assert !(os.networking.firewall.interfaces ? tailscale0);
assert
  map (p: p.appId) os.services.flatpak.packages == [
    "com.discordapp.Discord"
  ];
assert builtins.elem "brave-origin" (
  map flake.inputs.nixpkgs.lib.getName os.environment.systemPackages
);
assert os.environment.sessionVariables.BROWSER == "brave-origin";
assert !os.services.desktopManager.plasma6.enable;
assert !os.services.xserver.enable && !os.programs.xwayland.enable;
assert os.programs.luciole.enable;
assert os.programs.kdeconnect.enable;
assert builtins.all (name: !(builtins.elem name names)) [
  "heroic"
  "freecad"
  "platformio-core"
  "simple-scan"
  "lshw"
  "nmap"
  "nvme-cli"
  "eac-status"
  "boot-once"
  "eac-enroll-ca"
];
assert builtins.all (name: !(builtins.elem name groups)) [
  "docker"
  "vboxusers"
  "wireshark"
  "gamemode"
  "scanner"
  "lp"
];
{
  system = os.system.build.toplevel.drvPath;
}
