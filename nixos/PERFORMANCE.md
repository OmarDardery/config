# Performance and battery policy

The host uses the CachyOS release kernel, `power-profiles-daemon`, `zstd`
compressed RAM swap (`zramSwap`), and `systemd-oomd` across root, system and
user slices so heavy builds or containers on 14 GiB RAM recover cleanly instead
of freezing. There is no sched-ext daemon.

## Full-system tuning

- **Memory & I/O** (`system/performance.nix`): `zramSwap` runs with `zstd` at
  priority 100 alongside zram-oriented VM reclaim (`vm.swappiness=180`,
  `vm.page-cluster=0`), capped dirty buffers (`vm.dirty_ratio=10`,
  `vm.dirty_background_ratio=5`) with a 15-second writeback cadence to prevent
  copy stalls and cut SSD wakeups, retained directory cache
  (`vm.vfs_cache_pressure=50`), weekly `fstrim`, and `none`/`mq-deadline` I/O
  schedulers for NVMe and SATA/USB SSDs.
- **Networking** (`system/performance.nix`, `system/networking.nix`): TCP BBR +
  FQ pacing (`net.ipv4.tcp_congestion_control=bbr`, `net.core.default_qdisc=fq`,
  TCP Fast Open) and local `systemd-resolved` DNS caching (with mDNS/LLMNR off
  so it never conflicts with Avahi).
- **Wi-Fi latency** (`system/networking.nix`, `hardware.nix`): 802.11 power save
  is off, PCIe ASPM / firmware power save is disabled for `mt7921e`, `mt7925e`
  and `rtw89`, and network controllers are excluded from PCI runtime PM. These
  are the usual causes of ping spikes and packet loss in games (about 0.5-1 W
  on battery). If spikes persist, set `workstation.network.iwd = true;` to
  switch NetworkManager to iwd. `config-doctor` reports Wi-Fi power-save state.
  Fortnite traffic is UDP, so BBR/FQ cannot help it; queueing delay on a busy
  link (bufferbloat) is fixed with CAKE/SQM on the router.
- **Shutdown & Nix** (`system/base.nix`, `system/nix.nix`): `DefaultTimeoutStopSec=15s`
  prevents hung units from stalling reboots, `/tmp` cleans on boot, Nix builds
  run with `max-jobs=2` / `cores=4` at reduced scheduling priority, and weekly GC
  and store optimisation run at idle priority with randomized startup jitter.

## Battery (laptop)

The `power-policy` user service (`system/power.nix`, `scripts/power-policy.sh`)
reacts only to actual AC plug/unplug transitions (ignoring periodic battery
percentage ticks so manual Noctalia choices persist and idle wakeups stay low):

| State | Power profile | Panel refresh |
| --- | --- | --- |
| AC | balanced | 165 Hz |
| Battery | power-saver | 60 Hz |
| Game running under `gamemoderun` | performance | 165 Hz |

GameMode also renices games (`renice = 10`), allows `SCHED_ISO` soft real-time
scheduling and inhibits the screensaver.

Hardware-level power savers in `hardware.nix`:
- **CPU**: `amd_pstate=active` enables hardware-autonomous EPP driven directly
  by `power-profiles-daemon` (`power` on battery, `balance_performance` on AC),
  latest AMD microcode is loaded, and `nmi_watchdog=0` eliminates periodic PMU
  interrupts on idle cores.
- **Audio & PCIe**: `snd_hda_intel` powers down the audio codec/controller when
  silent (`power_save=1 power_save_controller=Y`), and udev enables kernel-managed
  runtime PM (`power/control=auto`) across PCIe devices so the AMD SoC can enter
  deep package sleep states.
- **GPUs & video decode**: The NVIDIA dGPU uses fine-grained runtime PM (D3cold
  when idle; wakes only for `nvidia-offload`). `LIBVA_DRIVER_NAME=radeonsi` and
  `mpv`'s `vo=gpu-next` / `hwdec=auto-safe` keep hardware video decoding on the
  AMD VCN engine so watching video never wakes the dGPU.
- **Charge cap**: The 80% charge limit in `hardware.nix` preserves battery
  longevity (at ~20% less single-charge runtime).

- **Background work**: the daily store optimisation and the weekly update only run on
  AC power. The bar plugins are patched in `pkgs/noctalia-plugins.nix` to poll less:

| What | As shipped | Here |
| --- | --- | --- |
| Screen recorder, not recording | a process every 2 s, 4 wake-ups a second | once a minute |
| App menus in the bar | 4 wake-ups a second | once a minute, faster only while a menu reopens |
| App menu helper heartbeat | 4 s | 30 s |
| Claude sessions / other devices | 2 s / 1 min | 10 s / 5 min |
| Battery watts / power mode | 5 s / 15 s | 10 s / 30 s |
| System tab in the control center | 2-10 s | 5-60 s |

### Before and after

`battery-check` measures five idle minutes on battery: watts, how long the NVIDIA GPU
slept, and which programs used the CPU. It changes nothing.

1. Before the rebuild: unplug, wait a minute, then `bash ~/config/scripts/battery-check.sh before`.
2. Rebuild and restart. Same brightness and same open apps, unplug, wait a minute, `battery-check after`.

`battery-check` alone shows both again.

If the NVIDIA GPU sleeps less than about 95%, `config-doctor` lists the programs holding
it. If that is only `umbriel` and you never plug a screen into a port wired to that GPU,
Umbriel can leave it closed; screens on those ports then stop working:

```nix
# nixos/home/umbriel.nix, in the settings
drm.ignored_pci_addresses = [ "0000:01:00.0" ];
```

### Left as they are

- Wi-Fi power saving stays off (0.5-1 W), because it causes ping spikes and lost packets.
- The laptop locks and turns the screen off when idle but does not suspend by itself
  (`idle.behavior.suspend` in `home/noctalia-settings.nix`). Closing the lid does.

Run `config-doctor` to check battery draw, CPU scaling/EPP, HDA audio power
save, PCI runtime PM coverage, zram usage, panel refresh rate, and dGPU state
(when the dGPU is `suspended`, `config-doctor` skips `nvidia-smi` so it stays
asleep).

For kernel or driver upgrades, use `config-apply --boot-only`, reboot, then run
`config-doctor`. Changes to drivers, display behavior and suspend/resume require
physical testing.
