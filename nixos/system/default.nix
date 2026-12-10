# Every module in this directory; each `workstation.*` bundle is toggled in configuration.nix.
{ lib, ... }:
{
  imports = map (name: ./. + "/${name}") (
    builtins.filter (name: name != "default.nix" && lib.hasSuffix ".nix" name) (
      builtins.attrNames (builtins.readDir ./.)
    )
  );
}
