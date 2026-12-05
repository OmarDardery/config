# Epic Games Launcher (official, AppImage)

Nix flake for Epic's official Linux launcher. Epic's AppImage is extracted
unmodified and run inside Steam's FHS runtime, which provides glibc, the host
GPU drivers and the userland GE-Proton needs. Self-update is disabled; the
version comes from `pins.json`.

```nix
# flake inputs
epic-games-launcher = {
  url = "path:./flakes/epic-games-launcher"; # or this directory's flake URL
  inputs.nixpkgs.follows = "nixpkgs";
};

# NixOS
imports = [ inputs.epic-games-launcher.nixosModules.default ];
programs.epic-games-launcher = {
  enable = true;
  extraEnv.PROTON_ENABLE_WAYLAND = "1"; # optional, passed to the launcher and games
};
```

- Try it: `nix run .#epic-games-launcher`
- Update the pin: `nix run .#update` from this directory. It follows Epic's
  download redirect and hashes the new AppImage only when the version changed.
  In this repository `config-apply` does it automatically.
- Unfree: the module needs `nixpkgs.config.allowUnfree` (or a predicate
  allowing `epic-games-launcher`).
- Data: `~/.local/share/com.epicgames.eglv2`. Login tokens use the Secret
  Service (GNOME Keyring), or fall back to a 0600 file.
