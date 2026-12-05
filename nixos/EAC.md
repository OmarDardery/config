# Easy Anti-Cheat Linux v2 (Fortnite)

`nixos/system/eac.nix` adds an `eac` NixOS specialisation that boots CachyOS's
prebuilt, CachyOS-signed `linux-cachyos-eac` kernel and matching signed NVIDIA
open modules through CachyOS-signed `systemd-boot`. Versions are not hand-pinned:
`pkgs/cachyos-eac.json` tracks whatever CachyOS currently publishes (see
[Staying current](#staying-current)).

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
   IOMMU in identity mode is normal kernel behavior). Other identity-mapped
   devices fail EAC, so the `eac` boot keeps the Ryzen AI NPU driver
   (`amdxdna`) unloaded and `eac-iommu-translate.service` switches driverless
   identity groups to DMA translation at boot. A `[FAIL] IOMMU is bypassed by`
   line names the device and how to fix it.

## Epic Games Launcher and `easyanticheat_eos`

`system/gaming.nix` enables the official Epic Games Launcher, packaged in
[`flakes/epic-games-launcher`](../flakes/epic-games-launcher) from Epic's AppImage
and run in Steam's FHS runtime (shared `/tmp`, `python3` for GE-Proton,
`PROTON_ENABLE_WAYLAND=1` because XWayland is disabled on Umbriel). On the
laptop, `DXVK_FILTER_DEVICE_NAME`/`VKD3D_FILTER_DEVICE_NAME=NVIDIA` render games
on the dGPU while the launcher's UI stays on the iGPU. Avoid the unofficial
Flathub `com.epicgames.launcher` Flatpak, which sandboxes EAC away from host
systemd/TPM.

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
   in `nixos/configuration.nix` (or a local module), and rebuild. NixOS installs
   the binary **unmodified** (nix-ld provides its loader and `libsystemd`) and
   declares the native `easyanticheat_eos.socket` and `easyanticheat_eos.service`
   units. After a failed start, run
   `sudo systemctl reset-failed easyanticheat_eos.service easyanticheat_eos.socket`.

## Launching Fortnite

1. Boot `NixOS (EAC)` (`sudo eac-boot-once`) and check `sudo eac-status`.
2. Start **Epic Games Launcher**, sign in, install Fortnite. The launcher
   downloads GE-Proton itself.
3. On first launch, approve the polkit password prompt: Epic installs the
   `easyanticheat_eos` service.
4. In Fortnite, set **Rendering Mode → DirectX 12**; Performance mode has been
   reported to hang NVIDIA laptop GPUs under Proton.
5. Optional: start the launcher with `gamemoderun epic-games-launcher` for the
   performance profile and 165 Hz while it runs.

## Staying current

CachyOS's mirror keeps only the latest `linux-cachyos-eac` build, so a fixed pin
stops downloading within days (Epic likewise serves only its newest launcher
AppImage, tracked in `flakes/epic-games-launcher/pins.json`). `config-apply` therefore runs `eac-update` before
every build: it reads `cachyos.db` and rewrites `nixos/pkgs/cachyos-eac.json`
with the current kernel, signed `nvidia-open` module, signed `systemd-boot`,
CA, and the exact `nvidia-utils` version that module was built against. The
same NVIDIA release drives `hardware.nvidia.package` on both the normal and EAC
kernels, so the kernel/driver pair is always the one CachyOS ships and tests.

- Manual refresh: `nix run .#eac-update` from the repository root.
- Skip for one apply: `config-apply --no-pin-update`.
- If the mirror is unreachable, the committed JSON is used. Commit the updated
  JSON so other checkouts build the same pair.

To disable the EAC specialisation entirely, set `workstation.eac.enable = false;`
in `nixos/configuration.nix`.
