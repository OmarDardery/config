# Prebuilt, CachyOS-signed Easy Anti-Cheat Linux v2 binary packages.
#
# EAC Linux v2 requires the bootloader, kernel and every loaded module to be
# signed by a CA on Epic's well-known list. Rebuilding or re-signing these files
# breaks the CachyOS signature, so they are unpacked verbatim from CachyOS's
# binary repository and pinned by SRI hash.
#
# Versions and hashes are not pinned by hand: pins.json is written by
# update.py from CachyOS's live repository,
# including the exact NVIDIA userspace release the signed open module was built
# against. A scheduled GitHub workflow refreshes it automatically.
{
  lib,
  stdenvNoCC,
  fetchurl,
  writeText,
  zstd,
  kmod,
}:
let
  pins = lib.importJSON ./pins.json;
  release = pins.kernel.version;
  kernelVersion = lib.head (lib.splitString "-" release);
  kernelRelease = lib.last (lib.splitString "-" release);
  modDirVersion = "${release}-cachyos-eac";
  baseVersion = lib.head (lib.splitString "-rc" kernelVersion);
  nvidiaVersion = pins.nvidia.version;
  caFingerprint = "2decb6430e3ad1221a4e6fd32000297f13be51dc76ab76f41f26fe44c5e836ad";

  fetchPackage = pin: fetchurl { inherit (pin) url hash; };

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

  # Stable linux-cachyos-eac configuration flags (extracted via
  # scripts/extract-ikconfig) used by NixOS modules at evaluation time without
  # triggering IFD.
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

  # mkDriver arguments for the NVIDIA userspace CachyOS paired with the signed
  # open module. nvidia-settings and nvidia-persistenced are unused here, so
  # only the .run installer and open module source hashes are needed.
  nvidiaDriverArgs = {
    version = nvidiaVersion;
    inherit (pins.nvidia) sha256_64bit openSha256;
    useSettings = false;
    usePersistenced = false;
  };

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
        src = fetchPackage pins.kernel;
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
          # nixpkgs' module aggregator merges per-module kmodigest certificates
          # into modules.cer; CachyOS modules carry real signatures instead.
          : > "$out/lib/modules/${modDirVersion}/modules.cer"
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
            isEnabled =
              option:
              lib.elem (configValue option) [
                "y"
                "m"
              ];
            isDisabled =
              option:
              !(lib.elem (configValue option) [
                "y"
                "m"
              ]);
          };
        };
      })
  ) { };

  nvidiaOpen = unpack {
    pname = "linux-cachyos-eac-nvidia-open";
    version = nvidiaVersion;
    description = "Prebuilt, CachyOS-signed NVIDIA open kernel modules for linux-cachyos-eac";
    src = fetchPackage pins.nvidiaOpen;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/modules"
      cp -a "usr/lib/modules/${modDirVersion}" "$out/lib/modules/${modDirVersion}"
      # Empty kmodigest certificates for nixpkgs' module aggregator (see kernel).
      find "$out/lib/modules" -name '*.ko*' -print0 | while IFS= read -r -d "" m; do
        : > "''${m%%.ko*}.ko.cer"
      done
      runHook postInstall
    '';
  };

  systemdBoot = unpack {
    pname = "systemd-boot-cachyos-signed";
    inherit (pins.systemdBoot) version;
    description = "systemd-boot signed with the CachyOS EAC Secure Boot key";
    src = fetchPackage pins.systemdBoot;
    installPhase = ''
      runHook preInstall
      install -Dm644 usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed "$out/systemd-bootx64.efi"
      runHook postInstall
    '';
  };

  ca = unpack {
    pname = "cachyos-eac-signing-key";
    inherit (pins.signingKey) version;
    description = "CachyOS EAC CA certificate for UEFI Secure Boot enrollment";
    src = fetchPackage pins.signingKey;
    installPhase = ''
      runHook preInstall
      install -Dm644 -t "$out/share/cachyos-eac" \
        usr/share/cachyos-eac/cachyos-eac-ca.crt \
        usr/share/cachyos-eac/cachyos-eac-ca.der
      runHook postInstall
    '';
  };
}
