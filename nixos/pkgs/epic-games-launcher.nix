# Official Epic Games Launcher (Linux Preview) AppImage wrapped in an FHS
# environment so Proton and Easy Anti-Cheat Linux v2 can access host game
# directories, systemd sockets and TPM sysfs without Flatpak sandboxing.
{
  lib,
  fetchurl,
  appimageTools,
}:
let
  pname = "epic-games-launcher";
  version = "0.125.0";

  src = fetchurl {
    name = "EpicGamesLauncher-${version}.AppImage";
    url = "https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/0.125.0%2Bg9b596b0/Linux/EpicGamesLauncher-x86_64.AppImage";
    hash = "sha256-cfPraPfDgITGYUvr0SQZfzKPlxby3+9tbVkAFdTF1FQ=";
  };

  appimageContents = appimageTools.extractType2 {
    inherit pname version src;
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  profile = ''
    # Read-only Nix store cannot self-update; updates arrive via nixos/pkgs/.
    export EGL_DISABLE_SELF_UPDATE=1
    # XWayland stays disabled on Umbriel, so default GE-Proton to native Wayland.
    export PROTON_ENABLE_WAYLAND="''${PROTON_ENABLE_WAYLAND:-1}"
    # Avoid WebKitGTK DMABUF rendering issues on NVIDIA + Wayland.
    export WEBKIT_DISABLE_DMABUF_RENDERER="''${WEBKIT_DISABLE_DMABUF_RENDERER:-1}"
  '';

  extraPkgs =
    pkgs: with pkgs; [
      alsa-lib
      bzip2
      cabextract
      cacert
      coreutils
      curl
      file
      findutils
      gamemode
      gawk
      gmp
      gnugrep
      gnused
      gnutar
      gnutls
      gst_all_1.gst-libav
      gst_all_1.gst-plugins-bad
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      gst_all_1.gst-plugins-ugly
      gst_all_1.gstreamer
      gzip
      krb5
      libdrm
      libglvnd
      libpulseaudio
      libsecret
      libtasn1
      libunwind
      libva
      libxkbcommon
      mangohud
      mesa
      nettle
      nspr
      nss
      ocl-icd
      openldap
      openssl
      p11-kit
      pipewire
      procps
      python3
      rsync
      SDL2
      systemd
      unzip
      util-linux
      vulkan-loader
      wayland
      xz
    ];

  multiPkgs =
    pkgs:
    appimageTools.defaultFhsEnvArgs.multiPkgs pkgs
    ++ (with pkgs; [
      alsa-lib
      curl
      gnutls
      libdrm
      libglvnd
      libpulseaudio
      libxcrypt
      libxml2
      mesa
      openssl
      p11-kit
      sqlite
      vulkan-loader
      zstd
    ]);

  extraInstallCommands = ''
    install -d "$out/share/applications" "$out/share/pixmaps"
    for f in ${appimageContents}/*.desktop; do
      [ -f "$f" ] || continue
      install -m 644 "$f" "$out/share/applications/${pname}.desktop"
      substituteInPlace "$out/share/applications/${pname}.desktop" \
        --replace-quiet 'Exec=AppRun' 'Exec=${pname}' \
        --replace-quiet 'Exec=/usr/bin/EpicGamesLauncher' 'Exec=${pname}' \
        --replace-quiet 'Exec=EpicGamesLauncher' 'Exec=${pname}'
    done
    if [ -d "${appimageContents}/usr/share/icons" ]; then
      cp -r --no-preserve=mode "${appimageContents}/usr/share/icons" "$out/share/"
    fi
    for icon in ${appimageContents}/*.png ${appimageContents}/*.svg; do
      [ -f "$icon" ] || continue
      install -m 644 "$icon" "$out/share/pixmaps/"
    done
  '';

  meta = {
    description = "Official Epic Games Launcher (Linux Preview)";
    homepage = "https://launcher.epicgames.com/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
