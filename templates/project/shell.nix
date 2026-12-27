# Tools for this project only. Find names on https://search.nixos.org/packages
{
  pkgs ? import <nixpkgs> { },
}:
pkgs.mkShell {
  packages = with pkgs; [
    # python3
    # (python3.withPackages (ps: with ps; [ numpy matplotlib ]))
    # nodejs
    # gcc
    # platformio-core
  ];

  # Environment variables, if the project needs any:
  # MY_SETTING = "value";
}
