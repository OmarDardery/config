# Easy Anti-Cheat Linux v2 (Fortnite)

`nixos/system/eac.nix` adds an `eac` NixOS specialisation that boots CachyOS's
prebuilt, CachyOS-signed `linux-cachyos-eac` kernel (`7.3.7-2`) and matching
signed NVIDIA open modules (`620.85.02`) through CachyOS-signed `systemd-boot`.

Your normal boot stays on `linux-cachyos-latest` (with `xpadneo` and unlocked
kernel defaults). Boot into `NixOS (EAC)` only when playing Fortnite or other
EAC Linux v2 titles; subsequent reboots return to your normal NixOS generation.

## How the boot chain works

EAC Linux v2 verifies that the boot manager, kernel and loaded modules were
signed by a CA recognized by Epic and measured into TPM 2.0 PCR 7, with
`lockdown=integrity`, `BPF` LSM active, IOMMU enabled (`iommu.passthrough=0`),
module signature enforcement (`module.sig_enforce=1`), and `kexec` disabled.

On every `nixos-rebuild switch` / `boot` (for `systemd-boot` hosts):

1. CachyOS-signed `systemd-boot` is copied verbatim to
   `/boot/EFI/systemd/systemd-bootx64.efi` and `/boot/EFI/BOOT/BOOTX64.EFI`.
2. The `eac` specialisation's CachyOS-signed kernel and NixOS-built initrd are
   copied to `/boot/EFI/nixos-eac/{vmlinuz,initrd}` with a dedicated boot entry
   at `/boot/loader/entries/nixos-eac.conf`.
3. Once local `sbctl` keys exist (`/var/lib/sbctl/keys/db/db.{key,pem}`), normal
   NixOS kernels (`/boot/EFI/nixos/*-bzImage.efi`) are signed automatically
   while CachyOS-signed images are strictly skipped so their single CachyOS
   signature stays intact.

## First-time Secure Boot setup

> **Warning:** Changing Secure Boot keys changes TPM PCR 7 measurements.
> Have any Windows BitLocker recovery key or TPM-bound LUKS passphrase ready
> before modifying firmware keys.

1. **Build and install the boot generation** (with Secure Boot still off):

   ```sh
   config-apply --boot-only
   ```

2. **Check UEFI firmware settings** (`systemctl reboot --firmware-setup`):
   - **TPM 2.0** (AMD fTPM / Intel PTT): **Enabled** (SHA-256 PCR bank active).
   - **IOMMU** (AMD-Vi / VT-d): **Enabled**.
   - **Secure Boot**: **Disabled**, then clear/delete Secure Boot keys to enter
     **Setup Mode** (on ASUS boards: *Advanced → Boot → Secure Boot → Key Management → Clear Secure Boot Keys*).
   - Boot back into NixOS.

3. **Review and enroll keys + sign normal NixOS kernels**:

   ```sh
   sudo eac-enroll-ca            # dry-run preview
   sudo eac-enroll-ca --execute  # enroll local keys + Microsoft + CachyOS EAC CA
   ```

   `eac-enroll-ca` deliberately omits `--firmware-builtin` to avoid duplicate-key
   Secure Boot violations on ASUS (including TUF A14) and Gigabyte boards. If
   you already have Secure Boot enabled with `sbctl` keys, it appends only the
   CachyOS EAC CA to `db` without needing Setup Mode.

4. **Enable Secure Boot** in UEFI firmware (`systemctl reboot --firmware-setup`)
   and verify a normal NixOS boot works.

5. **Boot into `NixOS (EAC)` and verify**:

   ```sh
   sudo eac-boot-once
   ```

   After booting into `NixOS (EAC)`, run:

   ```sh
   sudo eac-status
   ```

   Every check should report `[ OK ]` (an `[WARN]` about the AMD iGPU bypassing
   IOMMU in identity mode is normal kernel behavior).

## Heroic Games Launcher and `easyanticheat_eos`

`system/gaming.nix` installs `pkgs.heroic` (Nixpkgs' native FHS-wrapped Heroic
Games Launcher with `umu-launcher`, `python3`, `systemd` and
`PROTON_ENABLE_WAYLAND=1` since XWayland is disabled on Umbriel). Avoid the
unofficial Flathub `com.epicgames.launcher` Flatpak, which breaks Proton via
the document portal (`xdg-desktop-portal#1812`) and sandboxes EAC away from
host systemd/TPM.

`system/eac.nix` adds `systemd` (`libsystemd.so.0`) and `libstdc++.so.6` to
`programs.nix-ld.libraries` and creates the FHS directories and
`/usr/bin/systemctl` symlink that Epic's `EasyAntiCheat_EOS_Setup` expects.

If the first Fortnite launch still fails with
`Easy Anti-Cheat service installation failed with 13`:

1. Capture Epic's self-installer while launching Fortnite once:

   ```sh
   mkdir -p ~/eac-setup
   ( while :; do cp -a /tmp/EasyAntiCheat_EOS_Setup.* ~/eac-setup/ 2>/dev/null; sleep 0.2; done ) &
   # Launch Fortnite until the error dialog appears, then stop the loop:
   pkill -f 'cp -a /tmp/EasyAntiCheat'
   ```

2. Copy the binary to a local path outside Git (for example
   `/var/lib/easyanticheat_eos/EasyAntiCheat_EOS_Setup`), set
   `workstation.eac.serviceBinary = /var/lib/easyanticheat_eos/EasyAntiCheat_EOS_Setup;`
   in `nixos/configuration.nix` (or a local module), and rebuild. NixOS will
   patch the binary with `autoPatchelfHook` and declare the native
   `easyanticheat_eos.socket` and `easyanticheat_eos.service` units.

## Updating CachyOS EAC binary pins

CachyOS's repository keeps only the latest build of `linux-cachyos-eac`. When a
fetch fails, update the versions and SRI hashes in `nixos/pkgs/cachyos-eac.nix`
from `https://mirror.cachyos.org/repo/x86_64/cachyos/` (`linux-cachyos-eac`,
`linux-cachyos-eac-nvidia-open`, `systemd-boot-cachyos-signed`,
`cachyos-eac-signing-key`). If `linux-cachyos-eac-nvidia-open` moves to a newer
NVIDIA driver version, update `hardware.nvidia.package` in `nixos/hardware.nix`
to match (an evaluation assertion enforces version parity).

To disable the EAC specialisation entirely, set `workstation.eac.enable = false;`
in `nixos/configuration.nix`.
