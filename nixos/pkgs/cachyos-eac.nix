# Prebuilt, CachyOS-signed Easy Anti-Cheat Linux v2 binary packages.
#
# EAC Linux v2 requires the bootloader, kernel and every loaded module to be
# signed by a CA on Epic's well-known list. Rebuilding or re-signing these files
# breaks the CachyOS signature, so they are unpacked verbatim from CachyOS's
# binary repository and pinned by SRI hash.
#
# CachyOS only keeps the latest release on mirror.cachyos.org. When a fetch
# fails, update the versions and hashes below from:
#   https://mirror.cachyos.org/repo/x86_64/cachyos/
# and keep hardware.nix's NVIDIA userspace version aligned with nvidiaVersion.
{
  lib,
  stdenvNoCC,
  fetchurl,
  writeText,
  zstd,
  kmod,
}:
let
  kernelVersion = "7.3.5";
  kernelRelease = "2";
  release = "${kernelVersion}-${kernelRelease}";
  modDirVersion = "${release}-cachyos-eac";
  baseVersion = lib.head (lib.splitString "-rc" kernelVersion);
  nvidiaVersion = "620.73.04";
  systemdBootVersion = "262.2_1-1";
  signingKeyVersion = "1-2";
  caFingerprint = "2decb6430e3ad1221a4e6fd32000297f13be51dc76ab76f41f26fe44c5e836ad";

  fetchPackage =
    name: hash:
    fetchurl {
      url = "https://mirror.cachyos.org/repo/x86_64/cachyos/${name}.pkg.tar.zst";
      inherit hash;
    };

  unpack =
    {
      pname,
      version,
      src,
      installPhase,
      extraBuildInputs ? [ ],
      passthru ? _: { },
      description,
    }:
    stdenvNoCC.mkDerivation (finalAttrs: {
      inherit
        pname
        version
        src
        installPhase
        ;
      passthru = passthru finalAttrs;
      nativeBuildInputs = [ zstd ] ++ extraBuildInputs;
      unpackPhase = ''
        runHook preUnpack
        tar --zstd -xf "$src" usr
        runHook postUnpack
      '';
      dontConfigure = true;
      dontBuild = true;
      # Preserve PE and PKCS#7 module signatures byte-for-byte.
      dontStrip = true;
      dontPatchELF = true;
      dontPatchShebangs = true;
      dontFixup = true;
      meta = {
        inherit description;
        homepage = "https://github.com/CachyOS/linux-cachyos";
        platforms = [ "x86_64-linux" ];
        sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      };
    });

  # Known kernel configuration flags from linux-cachyos-eac 7.3.5-2 (extracted
  # via scripts/extract-ikconfig) used by NixOS modules at evaluation time
  # without triggering IFD.
  kernelConfig = {
    MODULES = "y";
    FW_LOADER = "y";
    IA32_EMULATION = "y";
    EFI_STUB = "y";
    IP_NF_MATCH_RPFILTER = "m";
    BPF_LSM = "y";
    SECURITY_LOCKDOWN_LSM = "y";
    SECURITY_LOCKDOWN_LSM_EARLY = "y";
    LOCK_DOWN_KERNEL_FORCE_INTEGRITY = "y";
    MODULE_SIG = "y";
    MODULE_SIG_FORCE = "y";
    AMD_IOMMU = "y";
    INTEL_IOMMU = "y";
    INTEL_IOMMU_DEFAULT_ON = "y";
    ZRAM = "m";
    TCP_CONG_BBR = "m";
    NET_SCH_FQ = "m";
    INPUT_UINPUT = "m";
    ARCH_MMAP_RND_BITS_MAX = "32";
    ARCH_MMAP_RND_COMPAT_BITS_MAX = "16";
    HIBERNATION = "n";
    ACPI_TABLE_UPGRADE = "n";
    RUST = "n";
  };

  configValue = option: kernelConfig.${option} or null;

  configfile = writeText "linux-cachyos-eac-${release}-config" (
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: value: if value == "n" then "# CONFIG_${name} is not set" else "CONFIG_${name}=${value}"
      ) kernelConfig
    )
    + "\n"
  );
in
{
  inherit
    kernelVersion
    kernelRelease
    modDirVersion
    nvidiaVersion
    caFingerprint
    ;

  kernel = lib.makeOverridable (
    {
      features ? { },
      kernelPatches ? [ ],
      randstructSeed ? "",
    }:
    lib.throwIf (kernelPatches != [ ] || randstructSeed != "")
      "linux-cachyos-eac is signed by CachyOS and cannot be patched or rebuilt"
      (unpack {
        pname = "linux-cachyos-eac";
        version = kernelVersion;
        description = "Prebuilt, CachyOS-signed kernel for Easy Anti-Cheat Linux v2";
        src = fetchPackage "linux-cachyos-eac-${release}-x86_64" "sha256-i5PoJSXsbmdX1rHY+yLGG0cJ+7YjmuqZEX6d+ZIHi/k=";
        extraBuildInputs = [ kmod ];
        installPhase = ''
          runHook preInstall
          modules="usr/lib/modules/${modDirVersion}"
          install -Dm644 "$modules/vmlinuz" "$out/bzImage"
          rm -f "$modules/vmlinuz" "$modules/pkgbase"
          mkdir -p "$out/lib/modules"
          cp -a "$modules" "$out/lib/modules/${modDirVersion}"
          # Generate modules.dep/modules.alias without touching any .ko.zst file.
          depmod -b "$out" "${modDirVersion}"
          runHook postInstall
        '';
        passthru = _: {
          inherit
            modDirVersion
            baseVersion
            configfile
            ;
          features = {
            efiBootStub = true;
            ia32Emulation = true;
            netfilterRPFilter = true;
          }
          // features;
          kernelAtLeast = lib.versionAtLeast baseVersion;
          kernelOlder = lib.versionOlder baseVersion;
          isLTS = false;
          isZen = false;
          target = "bzImage";
          buildDTBs = false;
          config = {
            getValue = configValue;
            isSet = option: configValue option != null;
            isYes = option: configValue option == "y";
            isNo = option: configValue option == "n";
            isModule = option: configValue option == "m";
            isEnabled = option: lib.elem (configValue option) [ "y" "m" ];
            isDisabled = option: !(lib.elem (configValue option) [ "y" "m" ]);
          };
        };
      })
  ) { };

  nvidiaOpen = unpack {
    pname = "linux-cachyos-eac-nvidia-open";
    version = nvidiaVersion;
    description = "Prebuilt, CachyOS-signed NVIDIA open kernel modules for linux-cachyos-eac";
    src = fetchPackage "linux-cachyos-eac-nvidia-open-${release}-x86_64" "sha256-HiU8372EjQTFLmm78gefNkCI6oF5v3FtxU/+POnTZb4=";
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/modules"
      cp -a "usr/lib/modules/${modDirVersion}" "$out/lib/modules/${modDirVersion}"
      runHook postInstall
    '';
  };

  systemdBoot = unpack {
    pname = "systemd-boot-cachyos-signed";
    version = systemdBootVersion;
    description = "systemd-boot signed with the CachyOS EAC Secure Boot key";
    src = fetchPackage "systemd-boot-cachyos-signed-${systemdBootVersion}-x86_64" "sha256-VVOov5qZydkkFEFOmRT7A1YIrr8AnDea8NNnJXqt/KY=";
    installPhase = ''
      runHook preInstall
      install -Dm644 usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed "$out/systemd-bootx64.efi"
      runHook postInstall
    '';
  };

  ca = unpack {
    pname = "cachyos-eac-signing-key";
    version = signingKeyVersion;
    description = "CachyOS EAC CA certificate for UEFI Secure Boot enrollment";
    src = fetchPackage "cachyos-eac-signing-key-${signingKeyVersion}-any" "sha256-qnr47+0KwggYoPxCMiFQckI3arqzJJusQVJN3ztLxI0=";
    installPhase = ''
      runHook preInstall
      install -Dm644 -t "$out/share/cachyos-eac" \
        usr/share/cachyos-eac/cachyos-eac-ca.crt \
        usr/share/cachyos-eac/cachyos-eac-ca.der
      runHook postInstall
    '';
  };
}
