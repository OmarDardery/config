#!/usr/bin/env bash
# Read-only post-boot checks for the NixOS desktop.
set -euo pipefail
printf 'Kernel: '; uname -r
printf 'Session: %s\n' "${XDG_SESSION_TYPE:-unknown}"
if command -v powerprofilesctl >/dev/null 2>&1; then
  printf 'Power profile: '; powerprofilesctl get || true
fi
if [[ -r /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver ]]; then
  driver=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver 2>/dev/null || echo '?')
  epp=$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null || true)
  printf 'CPU scaling: %s%s\n' "$driver" "${epp:+ (EPP: $epp)}"
fi
if [[ -r /sys/module/snd_hda_intel/parameters/power_save ]]; then
  printf 'Audio HDA power_save: %ss\n' "$(cat /sys/module/snd_hda_intel/parameters/power_save 2>/dev/null || echo '?')"
fi

has_nvidia_pci=false
nvidia_suspended=false
for gpu in /sys/bus/pci/drivers/nvidia/0000:*; do
  [[ -r "$gpu/power/runtime_status" ]] || continue
  has_nvidia_pci=true
  status=$(cat "$gpu/power/runtime_status" 2>/dev/null || echo '?')
  control=$(cat "$gpu/power/control" 2>/dev/null || echo '?')
  [[ "$status" == "suspended" ]] && nvidia_suspended=true
  printf 'NVIDIA %s: runtime %s, control %s\n' "${gpu##*/}" "$status" "$control"
done
if [[ "$nvidia_suspended" == true ]]; then
  printf 'NVIDIA GPU is suspended (D3cold); skipping nvidia-smi so it stays asleep.\n'
elif command -v nvidia-smi >/dev/null 2>&1; then
  printf '\nNVIDIA driver and GPU:\n'
  nvidia-smi --query-gpu=driver_version,name,pstate --format=csv,noheader || true
fi
if command -v lsmod >/dev/null 2>&1; then
  if lsmod | grep -q '^nvidia '; then
    printf 'NVIDIA kernel module: loaded\n'
  else
    printf 'NVIDIA kernel module: not loaded (normal on some offload configurations)\n'
  fi
fi
for battery in /sys/class/power_supply/BAT*/charge_control_end_threshold; do
  if [[ -r "$battery" ]]; then
    bat_dir=${battery%/*}
    printf 'Battery threshold (%s): %s%%\n' "${bat_dir##*/}" "$(cat "$battery" 2>/dev/null || echo '?')"
  fi
done
printf '\nBattery & Power:\n'
for supply in /sys/class/power_supply/*; do
  [[ -r "$supply/type" ]] || continue
  case "$(cat "$supply/type" 2>/dev/null || true)" in
    Mains)
      online=$(cat "$supply/online" 2>/dev/null || echo 0)
      printf '  AC (%s): %s\n' "${supply##*/}" "$([[ "$online" == 1 ]] && echo online || echo offline)"
      ;;
    Battery)
      name=${supply##*/}
      watts=""
      if [[ -r "$supply/power_now" ]]; then
        raw_power=$(cat "$supply/power_now" 2>/dev/null || true)
        [[ "$raw_power" =~ ^[0-9]+$ ]] && watts=$(( raw_power / 100000 ))
      elif [[ -r "$supply/current_now" && -r "$supply/voltage_now" ]]; then
        raw_cur=$(cat "$supply/current_now" 2>/dev/null || true)
        raw_volt=$(cat "$supply/voltage_now" 2>/dev/null || true)
        [[ "$raw_cur" =~ ^[0-9]+$ && "$raw_volt" =~ ^[0-9]+$ ]] && watts=$(( raw_cur * raw_volt / 100000000000 ))
      fi
      printf '  %s: %s%%, %s' "$name" "$(cat "$supply/capacity" 2>/dev/null || echo '?')" "$(cat "$supply/status" 2>/dev/null || echo '?')"
      [[ -n "$watts" ]] && printf ', draw %d.%d W' "$(( watts / 10 ))" "$(( watts % 10 ))"
      printf '\n'
      ;;
  esac
done
pci_total=0
pci_auto=0
for dev in /sys/bus/pci/devices/*/power/control; do
  [[ -r "$dev" ]] || continue
  pci_total=$(( pci_total + 1 ))
  [[ "$(cat "$dev" 2>/dev/null || true)" == "auto" ]] && pci_auto=$(( pci_auto + 1 ))
done
if (( pci_total > 0 )); then
  printf '  PCI runtime PM: %d/%d devices set to auto\n' "$pci_auto" "$pci_total"
fi
holders=$(find /proc/[0-9]*/fd -lname '/dev/nvidia*' 2>/dev/null | cut -d/ -f3 | sort -u || true)
if [[ -n "$holders" ]]; then
  printf '  Processes keeping the NVIDIA GPU awake:\n'
  for pid in $holders; do
    printf '    %s %s\n' "$pid" "$(cat "/proc/$pid/comm" 2>/dev/null || echo '?')"
  done
fi
if command -v umbriel >/dev/null 2>&1; then
  outputs=$(umbriel outputs --json 2>/dev/null || true)
  if [[ -n "$outputs" ]]; then
    jq -r '.[] | select(.enabled) | "  Refresh \(.name): \((.modes[] | select(.current)).refresh_mhz / 1000) Hz"' <<< "$outputs" || true
  fi
fi
if [[ "$has_nvidia_pci" == true ]]; then
  printf '  Expect "suspended" for NVIDIA on battery when no game or offloaded app runs.\n'
fi

if command -v systemd-analyze >/dev/null 2>&1; then
  printf '\nBoot timing:\n'
  systemd-analyze time || true
fi
if command -v systemctl >/dev/null 2>&1; then
  printf '\nFailed system units:\n'
  systemctl --failed --no-legend --plain || true
  printf '\nFailed user units:\n'
  systemctl --user --failed --no-legend --plain || true
fi
if command -v free >/dev/null 2>&1; then
  printf '\nMemory:\n'
  free -h
fi
if command -v zramctl >/dev/null 2>&1; then
  zram_out=$(zramctl --output NAME,ALGORITHM,DISKSIZE,DATA,COMPR,TOTAL 2>/dev/null || true)
  if [[ -n "$zram_out" ]]; then
    printf '\nzram:\n%s\n' "$zram_out"
  fi
fi
printf '\nWi-Fi:\n'
for wdev in /sys/class/net/*/wireless; do
  [[ -d "$wdev" ]] || continue
  iface=${wdev%/wireless}; iface=${iface##*/}
  driver=$(basename "$(readlink -f "/sys/class/net/$iface/device/driver" 2>/dev/null)" 2>/dev/null || echo '?')
  pci_pm=$(cat "/sys/class/net/$iface/device/power/control" 2>/dev/null || echo '?')
  ps='?'
  command -v iw >/dev/null 2>&1 && ps=$(iw dev "$iface" get power_save 2>/dev/null | awk '{print $NF}')
  printf '%s (%s): power save %s, PCI runtime PM %s (expected: off, on)\n' "$iface" "$driver" "${ps:-?}" "$pci_pm"
done
printf '\nUse journalctl -b -p err for errors and previous boot entries for comparisons.\n'
