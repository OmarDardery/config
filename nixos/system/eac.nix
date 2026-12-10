# Easy Anti-Cheat Linux v2 (Fortnite) via a separate CachyOS-signed kernel specialisation.
#
# NixOS (EAC) is the default boot entry: CachyOS's prebuilt signed
# linux-cachyos-eac kernel and signed NVIDIA open modules through CachyOS-signed
# systemd-boot with lockdown=integrity, BPF LSM, IOMMU and kexec disabled.
# Normal generations (CachyOS latest kernel plus out-of-tree modules such as
# xpadneo) stay in the boot menu and behind `boot-once normal`.
{
  config,
  lib,
  pkgs,
  isLaptop,
  ...
}:
let
  cfg = config.workstation.eac;
  inherit (pkgs) cachyosEac;

  eacStatus = pkgs.writeShellApplication {
    name = "eac-status";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      gnugrep
      gnused
      openssl
      sbctl
      sbsigntool
      systemd
      tpm2-tools
    ];
    text = builtins.readFile ../scripts/eac-status.sh;
  };

  bootOnce = pkgs.writeShellApplication {
    name = "boot-once";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      sbsigntool
      systemd
    ];
    text = builtins.readFile ../scripts/boot-once.sh;
  };

  eacEnrollCa = pkgs.writeShellApplication {
    name = "eac-enroll-ca";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      sbctl
      sbsigntool
      systemd
    ];
    text = builtins.readFile ../scripts/eac-enroll-ca.sh;
  };

  # Epic's helper is installed byte-for-byte (no patchelf/strip) so its own
  # integrity checks still pass; nix-ld supplies the ELF interpreter and
  # libsystemd.so.0 / libstdc++.so.6 at runtime.
  eacService =
    if cfg.serviceBinary == null then
      null
    else
      pkgs.runCommand "easyanticheat-eos" { } ''
        install -Dm755 ${cfg.serviceBinary} "$out/bin/easyanticheat_eos"
      '';
in
{
  options.workstation.eac = {
    enable = lib.mkEnableOption "Easy Anti-Cheat Linux v2 (Fortnite) via CachyOS-signed kernel specialisation";

    defaultBoot = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Make NixOS (EAC) the default systemd-boot entry instead of the latest normal generation.";
    };

    serviceBinary = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Optional path to a locally captured EasyAntiCheat_EOS_Setup binary.
        When set, installs it unmodified (run through nix-ld) and declares the
        native easyanticheat_eos socket and service (fallback if Epic's self-installer
        fails with error 13).
      '';
    };

    authorizedUids = lib.mkOption {
      type = lib.types.listOf lib.types.int;
      default = [ 1000 ];
      description = "UIDs authorized to connect to the Easy Anti-Cheat service when serviceBinary is set.";
    };
  };

  config = lib.mkMerge [
    {
      # One instance shared by this module and hardware.nix (NVIDIA driver pins).
      nixpkgs.overlays = [ (final: _: { cachyosEac = final.callPackage ../pkgs/cachyos-eac.nix { }; }) ];
    }
    (lib.mkIf cfg.enable (
      lib.mkMerge [
        {
          assertions = lib.optional isLaptop {
            assertion = cachyosEac.nvidiaOpen.version == config.hardware.nvidia.package.version;
            message = "CachyOS EAC NVIDIA open modules (${cachyosEac.nvidiaOpen.version}) must match hardware.nvidia.package (${config.hardware.nvidia.package.version}).";
          };

          specialisation.eac.configuration = {
            boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor cachyosEac.kernel);
            boot.kernelPatches = lib.mkForce [ ];

            # Exact LSM stack required by Easy Anti-Cheat Linux v2 and CachyOS eac-status.
            security.lsm = lib.mkForce [
              "landlock"
              "lockdown"
              "yama"
              "integrity"
              "bpf"
            ];

            # mkAfter guarantees EAC parameters come last on /proc/cmdline.
            boot.kernelParams = lib.mkAfter [
              "lockdown=integrity"
              "iommu.passthrough=0"
              "intel_iommu=on"
              "amd_iommu=on"
              "module.sig_enforce=1"
              "sysctl.kernel.kexec_load_disabled=1"
            ];

            boot.kernel.sysctl."kernel.kexec_load_disabled" = 1;

            # EAC v2 rejects any non-GPU device whose IOMMU group is in identity
            # (bypass) mode. The kernel puts PASID-capable devices such as the
            # Ryzen AI NPU (amdxdna) there by default. Keep the NPU unbound (games
            # do not use it) and switch every driverless, non-GPU identity group
            # to DMA translation before the desktop starts.
            boot.blacklistedKernelModules = [ "amdxdna" ];
            systemd.services.eac-iommu-translate = {
              description = "Enable IOMMU DMA translation for identity-mapped devices (EAC v2)";
              wantedBy = [ "sysinit.target" ];
              after = [ "systemd-udev-trigger.service" ];
              before = [ "display-manager.service" ];
              unitConfig.DefaultDependencies = false;
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
              };
              script = builtins.readFile ../scripts/eac-iommu-translate.sh;
            };

            # Unsigned out-of-tree modules cannot load under module.sig_enforce=1.
            hardware.xpadneo.enable = lib.mkForce false;

            # Keep the matching userspace/Vulkan/PRIME driver while swapping the
            # kernel module to CachyOS's prebuilt signed open module.
            hardware.nvidia.package = lib.mkIf isLaptop (
              lib.mkForce (config.hardware.nvidia.package // { open = cachyosEac.nvidiaOpen; })
            );
          };

          # Only run on the parent system (specialisations clear config.specialisation).
          boot.loader.systemd-boot.extraInstallCommands =
            lib.mkIf (config.specialisation ? eac && config.boot.loader.systemd-boot.enable)
              (
                let
                  eacSystem = config.specialisation.eac.configuration;
                  esp = config.boot.loader.efi.efiSysMountPoint;
                  eacKernel = "${eacSystem.boot.kernelPackages.kernel}/bzImage";
                  eacInitrd = "${eacSystem.system.build.initialRamdisk}/${eacSystem.system.boot.loader.initrdFile}";
                  eacEntry = pkgs.writeText "nixos-eac.conf" ''
                    title NixOS (EAC)
                    linux /EFI/nixos-eac/vmlinuz
                    initrd /EFI/nixos-eac/initrd
                    options init=${eacSystem.system.build.toplevel}/init ${toString eacSystem.boot.kernelParams}
                  '';
                in
                ''
                  esp=${lib.escapeShellArg esp}
                  ca=${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.crt

                  ${pkgs.coreutils}/bin/mkdir -p \
                    "$esp/EFI/systemd" "$esp/EFI/BOOT" "$esp/EFI/nixos-eac" "$esp/loader/entries"

                  # Install CachyOS-signed systemd-boot verbatim so firmware / PCR 7
                  # verifies the boot manager exclusively with the CachyOS EAC CA.
                  ${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f \
                    ${cachyosEac.systemdBoot}/systemd-bootx64.efi \
                    "$esp/EFI/systemd/systemd-bootx64.efi"
                  ${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f \
                    ${cachyosEac.systemdBoot}/systemd-bootx64.efi \
                    "$esp/EFI/BOOT/BOOTX64.EFI"

                  # Install the CachyOS-signed EAC kernel, NixOS-built initrd and dedicated
                  # systemd-boot entry. Never re-sign these files with a local key.
                  ${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f ${eacKernel} "$esp/EFI/nixos-eac/vmlinuz"
                  ${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f ${eacInitrd} "$esp/EFI/nixos-eac/initrd"
                  ${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f ${eacEntry} "$esp/loader/entries/nixos-eac.conf"

                  # Remember the latest normal generation for `boot-once normal`, then
                  # point the menu default at NixOS (EAC) when requested.
                  conf="$esp/loader/loader.conf"
                  normal=$(${pkgs.gnused}/bin/sed -n 's/^preferred //p' "$conf")
                  [ -n "$normal" ] || normal=$(${pkgs.gnused}/bin/sed -n 's/^default //p' "$conf")
                  case "$normal" in
                    "" | nixos-eac.conf | *"*"*) ;;
                    *) printf '%s\n' "$normal" > "$esp/EFI/nixos-eac/normal-entry" ;;
                  esac
                  ${lib.optionalString cfg.defaultBoot ''
                    ${pkgs.gnused}/bin/sed -i -e '/^preferred /d' -e 's/^default .*/default nixos-eac.conf/' "$conf"
                  ''}
                  # Confirm CachyOS signatures remained intact after copying to the ESP.
                  ${pkgs.sbsigntool}/bin/sbverify --cert "$ca" "$esp/EFI/systemd/systemd-bootx64.efi" >/dev/null
                  ${pkgs.sbsigntool}/bin/sbverify --cert "$ca" "$esp/EFI/nixos-eac/vmlinuz" >/dev/null

                  # Once local sbctl keys exist, sign normal NixOS kernels automatically so
                  # regular generations stay bootable under Secure Boot while strictly
                  # skipping CachyOS-signed images.
                  if [ -f /var/lib/sbctl/keys/db/db.key ] && [ -f /var/lib/sbctl/keys/db/db.pem ]; then
                    (
                      shopt -s nullglob
                      for img in "$esp"/EFI/nixos/*-bzImage.efi; do
                        if ${pkgs.sbsigntool}/bin/sbverify --cert "$ca" "$img" >/dev/null 2>&1; then
                          continue
                        fi
                        if ${pkgs.sbsigntool}/bin/sbverify --cert /var/lib/sbctl/keys/db/db.pem "$img" >/dev/null 2>&1; then
                          continue
                        fi
                        ${pkgs.sbsigntool}/bin/sbsign \
                          --key /var/lib/sbctl/keys/db/db.key \
                          --cert /var/lib/sbctl/keys/db/db.pem \
                          --output "$img" "$img"
                      done
                    )
                  fi
                ''
              );

          # Expose the CachyOS EAC CA for enrollment and runtime verification.
          environment.etc."cachyos-eac/cachyos-eac-ca.crt".source =
            "${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.crt";
          environment.etc."cachyos-eac/cachyos-eac-ca.der".source =
            "${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.der";

          # Epic's EasyAntiCheat_EOS_Setup / easyanticheat_eos ELF binary links
          # against libsystemd.so.0 and libstdc++.so.6.
          programs.nix-ld.libraries = [
            pkgs.systemd
            pkgs.stdenv.cc.cc.lib
          ];

          # FHS directories and systemctl path expected by Epic's EAC Linux v2
          # service installer when invoked via pkexec / systemd-run.
          systemd.tmpfiles.rules = [
            "d /usr/lib 0755 root root -"
            "d /usr/lib/systemd 0755 root root -"
            "d /usr/lib/systemd/system 0755 root root -"
            "d /usr/lib/systemd/system/sockets.target.d 0755 root root -"
            "d /usr/lib/tmpfiles.d 0755 root root -"
            "d /usr/libexec 0755 root root -"
            "d /usr/local/bin 0755 root root -"
            "d /usr/local/sbin 0755 root root -"
            "d /usr/local/lib/systemd/system 0755 root root -"
            "d /usr/share/dbus-1/system.d 0755 root root -"
            "d /usr/share/polkit-1/actions 0755 root root -"
            "d /var/lib/easyanticheat_eos 0755 root root -"
            "d /var/lib/easyanticheat_eos/authorizedusers 0755 root root -"
            "L+ /usr/bin/systemctl - - - - /run/current-system/sw/bin/systemctl"
          ];

          environment.systemPackages = [
            eacStatus
            bootOnce
            eacEnrollCa
            pkgs.efibootmgr
            pkgs.sbctl
            pkgs.sbsigntool
            pkgs.tpm2-tools
          ];
        }

        (lib.mkIf (eacService != null) {
          systemd.sockets.easyanticheat_eos = {
            description = "Easy Anti-Cheat (Epic Online Services) activation socket";
            documentation = [ "https://easy.ac" ];
            wantedBy = [ "sockets.target" ];
            socketConfig.ListenSequentialPacket = "@easyanticheat_eos";
          };

          systemd.services.easyanticheat_eos = {
            description = "Easy Anti-Cheat (Epic Online Services)";
            documentation = [ "https://easy.ac" ];
            requires = [ "easyanticheat_eos.socket" ];
            startLimitIntervalSec = 10;
            startLimitBurst = 20;
            serviceConfig = {
              ExecStart = "${eacService}/bin/easyanticheat_eos";
              Type = "notify";
              NotifyAccess = "main";
              NonBlocking = "yes";
              TimeoutStartSec = 10;
              Environment = [
                "EAC_MODE_SERVICE=1"
                # systemd services do not inherit the session's nix-ld variables.
                "NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so"
                "NIX_LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib"
              ];
            };
          };

          systemd.tmpfiles.rules = [
            "L+ /usr/local/bin/easyanticheat_eos - - - - ${eacService}/bin/easyanticheat_eos"
          ]
          ++ map (
            uid: "f /var/lib/easyanticheat_eos/authorizedusers/${toString uid} 0644 root root -"
          ) cfg.authorizedUids;
        })
      ]
    ))
  ];
}
