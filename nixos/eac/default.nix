# Fortnite's anti-cheat only runs on a kernel signed by someone Epic trusts.
# CachyOS publishes one, with matching NVIDIA modules and boot loader; this adds
# it as "NixOS (EAC)", the default in the boot menu.
#
# The files must stay exactly as CachyOS signed them. pins.json names them and is
# written by update.py, which `up` and the weekly update run.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs) cachyosEac;
  inherit (config.hardware.nvidia) package;
in
{
  nixpkgs.overlays = [ (final: _: { cachyosEac = final.callPackage ./kernel.nix { }; }) ];

  assertions = [
    {
      assertion = cachyosEac.nvidiaOpen.version == package.version;
      message = "The signed NVIDIA modules (${cachyosEac.nvidiaOpen.version}) do not match the driver (${package.version}).";
    }
  ];

  specialisation.eac.configuration = {
    boot.kernelPackages = lib.mkForce (pkgs.linuxPackagesFor cachyosEac.kernel);
    boot.kernelPatches = lib.mkForce [ ];
    hardware.nvidia.package = lib.mkForce (package // { open = cachyosEac.nvidiaOpen; });
    # Not signed by CachyOS, so it could not load.
    hardware.xpadneo.enable = lib.mkForce false;

    # What the anti-cheat checks for, in the order it expects.
    security.lsm = lib.mkForce [
      "landlock"
      "lockdown"
      "yama"
      "integrity"
      "bpf"
    ];
    boot.kernelParams = lib.mkAfter [
      "lockdown=integrity"
      "iommu.passthrough=0"
      "intel_iommu=on"
      "amd_iommu=on"
      "module.sig_enforce=1"
      "sysctl.kernel.kexec_load_disabled=1"
    ];
    boot.kernel.sysctl."kernel.kexec_load_disabled" = 1;

    # It refuses devices that reach memory unchecked. The AI chip does by default:
    # leave it unused and switch every such device over before the desktop starts.
    boot.blacklistedKernelModules = [ "amdxdna" ];
    systemd.services.eac-iommu-translate = {
      description = "Memory protection for all devices, for Easy Anti-Cheat";
      wantedBy = [ "sysinit.target" ];
      after = [ "systemd-udev-trigger.service" ];
      before = [ "display-manager.service" ];
      unitConfig.DefaultDependencies = false;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = builtins.readFile ./iommu.sh;
    };
  };

  # Put the signed files on the boot partition. Specialisations have none themselves.
  boot.loader.systemd-boot.extraInstallCommands =
    lib.mkIf (config.specialisation ? eac && config.boot.loader.systemd-boot.enable)
      (
        let
          eac = config.specialisation.eac.configuration;
          entry = pkgs.writeText "nixos-eac.conf" ''
            title NixOS (EAC)
            linux /EFI/nixos-eac/vmlinuz
            initrd /EFI/nixos-eac/initrd
            options init=${eac.system.build.toplevel}/init ${toString eac.boot.kernelParams}
          '';
          install = "${pkgs.coreutils}/bin/cp --no-preserve=mode,ownership -f";
          sed = "${pkgs.gnused}/bin/sed";
          verify = "${pkgs.sbsigntool}/bin/sbverify --cert";
        in
        ''
          esp=${lib.escapeShellArg config.boot.loader.efi.efiSysMountPoint}
          ca=${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.crt
          ${pkgs.coreutils}/bin/mkdir -p \
            "$esp/EFI/systemd" "$esp/EFI/BOOT" "$esp/EFI/nixos-eac" "$esp/loader/entries"

          ${install} ${cachyosEac.systemdBoot}/systemd-bootx64.efi "$esp/EFI/systemd/systemd-bootx64.efi"
          ${install} ${cachyosEac.systemdBoot}/systemd-bootx64.efi "$esp/EFI/BOOT/BOOTX64.EFI"
          ${install} ${eac.boot.kernelPackages.kernel}/bzImage "$esp/EFI/nixos-eac/vmlinuz"
          ${install} ${eac.system.build.initialRamdisk}/${eac.system.boot.loader.initrdFile} "$esp/EFI/nixos-eac/initrd"
          ${install} ${entry} "$esp/loader/entries/nixos-eac.conf"

          # Keep the name of the newest normal entry for `boot-normal`, then make EAC the default.
          conf="$esp/loader/loader.conf"
          normal=$(${sed} -n 's/^preferred //p' "$conf")
          [ -n "$normal" ] || normal=$(${sed} -n 's/^default //p' "$conf")
          case "$normal" in
            "" | nixos-eac.conf | *"*"*) ;;
            *) printf '%s\n' "$normal" > "$esp/EFI/nixos-eac/normal-entry" ;;
          esac
          ${sed} -i -e '/^preferred /d' -e 's/^default .*/default nixos-eac.conf/' "$conf"

          ${verify} "$ca" "$esp/EFI/systemd/systemd-bootx64.efi" >/dev/null
          ${verify} "$ca" "$esp/EFI/nixos-eac/vmlinuz" >/dev/null

          # Secure Boot: sign the normal kernels with this laptop's own key, if it has one.
          key=/var/lib/sbctl/keys/db/db
          if [ -f $key.key ] && [ -f $key.pem ]; then
            for img in "$esp"/EFI/nixos/*-bzImage.efi; do
              [ -e "$img" ] || continue
              ${verify} "$ca" "$img" >/dev/null 2>&1 && continue
              ${verify} $key.pem "$img" >/dev/null 2>&1 && continue
              ${pkgs.sbsigntool}/bin/sbsign --key $key.key --cert $key.pem --output "$img" "$img"
            done
          fi
        ''
      );
  hm.home.shellAliases.boot-normal = "sudo sh -c 'systemctl reboot --boot-loader-entry=$(cat /boot/EFI/nixos-eac/normal-entry)'";

  # Epic installs its own service on the first start of Fortnite. It looks for these
  # libraries and folders, which NixOS does not have.
  programs.nix-ld.libraries = [
    pkgs.systemd
    pkgs.stdenv.cc.cc.lib
  ];
  systemd.tmpfiles.rules =
    map (folder: "d ${folder} 0755 root root -") [
      "/usr/lib"
      "/usr/lib/systemd"
      "/usr/lib/systemd/system"
      "/usr/lib/systemd/system/sockets.target.d"
      "/usr/lib/tmpfiles.d"
      "/usr/libexec"
      "/usr/local/bin"
      "/usr/local/sbin"
      "/usr/local/lib/systemd/system"
      "/usr/share/dbus-1/system.d"
      "/usr/share/polkit-1/actions"
      "/var/lib/easyanticheat_eos"
      "/var/lib/easyanticheat_eos/authorizedusers"
    ]
    ++ [ "L+ /usr/bin/systemctl - - - - /run/current-system/sw/bin/systemctl" ];

  # Secure Boot keys, and the certificate to enroll in the firmware.
  environment.etc."cachyos-eac/cachyos-eac-ca.crt".source =
    "${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.crt";
  environment.etc."cachyos-eac/cachyos-eac-ca.der".source =
    "${cachyosEac.ca}/share/cachyos-eac/cachyos-eac-ca.der";
  environment.systemPackages = with pkgs; [
    efibootmgr
    sbctl
    sbsigntool
  ];
}
