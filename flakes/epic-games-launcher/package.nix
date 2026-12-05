# Official Epic Games Launcher for Linux, from Epic's AppImage.
#
# The AppImage bundles its own GTK, WebKitGTK and GStreamer (linuxdeploy), so it
# is extracted unmodified and run inside Steam's FHS runtime, which supplies
# glibc, the host GPU drivers and the multiarch userland that the GE-Proton
# builds the launcher downloads need (python3 for the `proton` script).
{
  lib,
  fetchurl,
  appimageTools,
  steam,
  runCommand,
  # Extra packages/libraries/environment for the runtime games run in.
  extraPkgs ? pkgs: [ ],
  extraLibraries ? pkgs: [ ],
  extraEnv ? { },
}:
let
  pins = lib.importJSON ./pins.json;
  pname = "epic-games-launcher";
  # Version without the "+g<build>" suffix, which is not valid in store names.
  version = lib.head (lib.splitString "+" pins.version);

  src = fetchurl {
    inherit (pins) url hash;
    name = "EpicGamesLauncher-${version}-x86_64.AppImage";
  };

  extracted = appimageTools.extract { inherit pname version src; };

  # Desktop entry and icons pointing at the wrapped launcher.
  desktopItems = runCommand "${pname}-desktop-${version}" { } ''
    install -Dm644 ${extracted}/epic-games-launcher.desktop \
      $out/share/applications/epic-games-launcher.desktop
    substituteInPlace $out/share/applications/epic-games-launcher.desktop \
      --replace-fail 'Exec=EpicGamesLauncher' 'Exec=epic-games-launcher'
    cp -r ${extracted}/usr/share/icons $out/share/icons
  '';
in
steam.buildRuntimeEnv {
  inherit pname version;

  extraPkgs =
    pkgs:
    with pkgs;
    [
      python3 # GE-Proton's `proton` script
      xrandr
      SDL2
      libgcrypt
      libgpg-error
      e2fsprogs
      gmp
    ]
    ++ extraPkgs pkgs;
  inherit extraLibraries;

  extraEnv = {
    # The store copy is read-only; versions come from pins.json (`nix run .#update`).
    EGL_DISABLE_SELF_UPDATE = "1";
    # Wine's WoW64 mode needs only the 64-bit side of the runtime.
    PROTON_USE_WOW64 = "1";
  }
  // extraEnv;

  runScript = "${extracted}/AppRun";

  # Epic's Easy Anti-Cheat service installer exchanges files through the host /tmp.
  privateTmp = false;

  extraInstallCommands = ''
    mkdir -p $out/share
    ln -s ${desktopItems}/share/applications $out/share/applications
    ln -s ${desktopItems}/share/icons $out/share/icons
  '';

  passthru = {
    inherit src extracted;
    upstreamVersion = pins.version;
  };

  meta = {
    description = "Official Epic Games Launcher for Linux (AppImage)";
    homepage = "https://store.epicgames.com/download";
    license = lib.licenses.unfree;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
