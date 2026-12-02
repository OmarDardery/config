{ ... }:
{
  imports = [
    ./backups.nix
    ./base.nix
    ./networking.nix
    ./nix.nix
    ./performance.nix
    ./power.nix
    ./gaming.nix
    ./eac.nix
    ./engineering.nix
    ./containers.nix
    ./printing.nix
    ./diagnostics.nix
    ./tailscale.nix
    ./wireshark.nix
    ./flatpak.nix
    ./desktop.nix
    ./greeter.nix
    ./applications
  ];
}
