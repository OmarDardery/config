#!/usr/bin/env python3
"""Exercise power-policy, doctor and shared Zsh notification helpers in isolation."""
import fcntl
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import tomllib
import unittest

ROOT = Path(__file__).resolve().parents[1]

POWER_STUB = r'''
import json, os, pathlib, sys
name = pathlib.Path(sys.argv[0]).name
args = sys.argv[1:]
root = pathlib.Path(os.environ['TEST_ROOT'])
with (root/'events').open('a') as f: f.write(json.dumps([name, *args])+'\n')
if name == 'powerprofilesctl':
    state = root/'profile'
    if args == ['get']:
        print(state.read_text().strip() if state.exists() else 'balanced')
    elif len(args) == 2 and args[0] == 'set':
        state.write_text(args[1] + '\n')
elif name == 'umbriel' and args == ['outputs', '--json']:
    cur = int((root/'refresh').read_text().strip())
    print(json.dumps([{
        'name': 'eDP-1', 'make': 'BOE', 'model': 'NE140QDM-NX7', 'enabled': True,
        'modes': [
            {'width': 2560, 'height': 1600, 'refresh_mhz': 165000, 'current': cur == 165000},
            {'width': 2560, 'height': 1600, 'refresh_mhz': 60000, 'current': cur == 60000},
        ],
    }]))
elif name == 'wlr-randr':
    mode = args[args.index('--mode') + 1]
    (root/'refresh').write_text('60000\n' if '@60' in mode else '165000\n')
elif name == 'udevadm':
    import time
    supply = root/'power_supply'/'ACAD'/'online'
    profile = root/'profile'
    for raw in (root/'udev_plan').read_text().splitlines():
        if raw.startswith('AC='):
            supply.write_text(raw.split('=', 1)[1] + '\n')
        elif raw.startswith('WAIT='):
            expected = raw.split('=', 1)[1]
            for _ in range(100):
                if profile.exists() and profile.read_text().strip() == expected:
                    break
                time.sleep(0.02)
        else:
            print(raw, flush=True)
            time.sleep(0.03)
'''


class PowerPolicy(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.supply = self.root / 'power_supply'
        (self.supply / 'ACAD').mkdir(parents=True)
        (self.supply / 'ACAD' / 'type').write_text('Mains\n')
        (self.supply / 'ACAD' / 'online').write_text('1\n')
        (self.supply / 'BAT0').mkdir(parents=True)
        (self.supply / 'BAT0' / 'type').write_text('Battery\n')
        (self.root / 'profile').write_text('balanced\n')
        (self.root / 'refresh').write_text('165000\n')
        for cmd in ['powerprofilesctl', 'umbriel', 'wlr-randr', 'udevadm']:
            p = self.bin / cmd
            p.write_text(f'#!{sys.executable}\n' + POWER_STUB)
            p.chmod(0o755)
        self.env = dict(
            os.environ,
            TEST_ROOT=str(self.root),
            POWER_SUPPLY_DIR=str(self.supply),
            XDG_RUNTIME_DIR=str(self.root / 'run'),
            PATH=f'{self.bin}:/usr/bin:/bin',
        )
        (self.root / 'run').mkdir()

    def run_policy(self, *args):
        script = 'set -euo pipefail\n' + (ROOT / 'nixos/scripts/power-policy.sh').read_text()
        result = subprocess.run(
            ['bash', '-c', script, 'power-policy', *args],
            env=self.env, capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return result

    def events(self, name=None):
        p = self.root / 'events'
        rows = [json.loads(line) for line in p.read_text().splitlines()] if p.exists() else []
        return [row for row in rows if name is None or row[0] == name]

    def test_ac_battery_and_game_transitions(self):
        (self.supply / 'ACAD' / 'online').write_text('0\n')
        self.run_policy('apply')
        self.assertEqual((self.root / 'profile').read_text().strip(), 'power-saver')
        self.assertEqual((self.root / 'refresh').read_text().strip(), '60000')

        self.run_policy('game-start')
        self.assertEqual((self.root / 'profile').read_text().strip(), 'performance')
        self.assertEqual((self.root / 'refresh').read_text().strip(), '165000')

        self.run_policy('game-end')
        self.assertEqual((self.root / 'profile').read_text().strip(), 'power-saver')
        self.assertEqual((self.root / 'refresh').read_text().strip(), '60000')

    def test_watch_ignores_battery_ticks_and_reacts_to_ac_changes(self):
        (self.root / 'udev_plan').write_text('\n'.join([
            'UDEV  [1.0] change   /devices/power_supply/BAT0 (power_supply)',
            'UDEV  [2.0] change   /devices/power_supply/BAT0 (power_supply)',
            'AC=0',
            'UDEV  [3.0] change   /devices/power_supply/ACAD (power_supply)',
            'WAIT=power-saver',
            'UDEV  [3.1] change   /devices/power_supply/BAT0 (power_supply)',
            'AC=1',
            'UDEV  [4.0] change   /devices/power_supply/ACAD (power_supply)',
            'WAIT=balanced',
        ]) + '\n')
        self.run_policy('watch')
        sets = [e[2] for e in self.events('powerprofilesctl') if e[1] == 'set']
        self.assertEqual(sets, ['power-saver', 'balanced'])
        # Initial apply + unplug + replug = 3 umbriel queries (none for the 3 battery ticks).
        self.assertEqual(len(self.events('umbriel')), 3)


class DoctorScript(unittest.TestCase):
    def test_runs_cleanly_without_gpu_or_compositor(self):
        result = subprocess.run(
            ['bash', str(ROOT / 'scripts/doctor.sh')],
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn('Kernel:', result.stdout)
        self.assertNotIn('Expect "suspended" for NVIDIA', result.stdout)


class BatteryCheck(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.battery = {'type': 'Battery', 'status': 'Discharging', 'power_now': 8500000, 'energy_full': 73000000}
        self.write('class/power_supply/BAT1', **self.battery)
        self.write('class/power_supply/mouse', type='Battery', scope='Device', status='Discharging')
        self.write('class/backlight/amdgpu_bl1', brightness=50, max_brightness=200)
        self.write('bus/pci/devices/0000:01:00.0', vendor='0x10de', **{'class': '0x030000'})
        self.write('bus/pci/devices/0000:01:00.0/power', runtime_active_time=10, runtime_suspended_time=90)

    def write(self, path, **values):
        (self.root / path).mkdir(parents=True, exist_ok=True)
        for name, value in values.items():
            (self.root / path / name).write_text(f'{value}\n')

    def run_check(self, *args):
        env = dict(os.environ, BATTERY_CHECK_SYS=str(self.root), XDG_STATE_HOME=str(self.root / 'state'),
                   BATTERY_CHECK_MINUTES='0.034', BATTERY_CHECK_STEP='1')
        return subprocess.run(['bash', str(ROOT / 'scripts/battery-check.sh'), *args],
                              env=env, capture_output=True, text=True)

    def test_compares_before_and_after(self):
        result = self.run_check('before')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.write('class/power_supply/BAT1', power_now=6000000)
        result = self.run_check('after')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertRegex(result.stdout, r'Average draw +8\.5 W +6\.0 W')
        self.assertRegex(result.stdout, r'last +8\.6 h +12\.2 h')
        self.assertRegex(result.stdout, r'brightness +25% +25%')
        self.assertIn('Most CPU time, after:', result.stdout)
        self.assertEqual(self.run_check().stdout.splitlines()[0].split(), ['before', 'after'])

    def test_needs_the_charger_unplugged(self):
        self.write('class/power_supply/BAT1', status='Charging')
        result = self.run_check('before')
        self.assertEqual(result.returncode, 1)
        self.assertFalse((self.root / 'state').exists())


class ZshHelpers(unittest.TestCase):
    @unittest.skipUnless(shutil.which('zsh'), 'zsh not installed')
    def test_long_command_notification_and_tui_skip(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            bin_dir = root / 'bin'
            bin_dir.mkdir()
            log = root / 'notify.log'
            notify = bin_dir / 'notify-send'
            notify.write_text(f'#!/usr/bin/env bash\nprintf "%s\\n" "$*" >> "{log}"\n')
            notify.chmod(0o755)
            common = ROOT / 'non-nixos/dotfiles/zsh/common.zsh'
            script = f'''
source "{common}"
_cachy_notify_start "make all"
_cachy_command_started=$(( EPOCHREALTIME - 12 ))
(exit 0); _cachy_notify_finish
_cachy_notify_start "cargo test"
_cachy_command_started=$(( EPOCHREALTIME - 15 ))
(exit 1); _cachy_notify_finish
_cachy_notify_start "nvim init.lua"
_cachy_command_started=$(( EPOCHREALTIME - 20 ))
(exit 0); _cachy_notify_finish
sleep 0.2
'''
            env = dict(os.environ, WAYLAND_DISPLAY='wayland-1', PATH=f'{bin_dir}:/usr/bin:/bin')
            result = subprocess.run(['zsh', '-i', '-c', script], env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertNotIn('read-only variable', result.stderr)
            lines = sorted(log.read_text().splitlines())
            self.assertEqual(len(lines), 2, lines)
            self.assertTrue(any('-u low -- Terminal command make: Finished' in l for l in lines), lines)
            self.assertTrue(any('-u normal -- Terminal command cargo: Failed' in l for l in lines), lines)


class XournalppTabletButtonsTest(unittest.TestCase):
    def run_patcher(self, settings_path: Path) -> subprocess.CompletedProcess:
        script = ROOT / 'nixos/scripts/xournalpp-tablet-buttons.py'
        return subprocess.run(
            ['python3', str(script), str(settings_path)],
            capture_output=True,
            text=True,
        )

    def test_creates_settings_with_stylus_defaults(self):
        import xml.etree.ElementTree as ET

        with tempfile.TemporaryDirectory() as tmp:
            settings = Path(tmp) / 'xournalpp/settings.xml'
            res = self.run_patcher(settings)
            self.assertEqual(res.returncode, 0, res.stderr)
            root = ET.parse(settings).getroot()
            self.assertEqual(root.tag, 'settings')
            btn = root.find("./data[@name='buttonConfig']")
            self.assertIsNotNone(btn)
            self.assertEqual(btn.find("./data[@name='stylus']/attribute[@name='tool']").attrib['value'], 'eraser')
            self.assertEqual(btn.find("./data[@name='stylus']/attribute[@name='eraserMode']").attrib['value'], 'none')
            self.assertEqual(btn.find("./data[@name='stylus2']/attribute[@name='tool']").attrib['value'], 'hand')
            self.assertEqual(btn.find("./data[@name='eraser']/attribute[@name='tool']").attrib['value'], 'eraser')

    def test_updates_none_defaults_and_preserves_custom_preferences(self):
        import xml.etree.ElementTree as ET

        with tempfile.TemporaryDirectory() as tmp:
            settings = Path(tmp) / 'settings.xml'
            settings.write_text(
                '<?xml version="1.0" encoding="UTF-8"?>\n'
                '<settings>\n'
                '  <property name="pressureSensitivity" value="true"/>\n'
                '  <data name="buttonConfig">\n'
                '    <data name="stylus">\n'
                '      <attribute name="tool" type="string" value="none"/>\n'
                '    </data>\n'
                '    <data name="stylus2">\n'
                '      <attribute name="tool" type="string" value="selectRegion"/>\n'
                '    </data>\n'
                '  </data>\n'
                '</settings>\n'
            )
            res = self.run_patcher(settings)
            self.assertEqual(res.returncode, 0, res.stderr)
            root = ET.parse(settings).getroot()
            # Existing unrelated property stays intact.
            self.assertEqual(root.find("./property[@name='pressureSensitivity']").attrib['value'], 'true')
            btn = root.find("./data[@name='buttonConfig']")
            # "none" was upgraded to eraser; custom "selectRegion" was preserved.
            self.assertEqual(btn.find("./data[@name='stylus']/attribute[@name='tool']").attrib['value'], 'eraser')
            self.assertEqual(btn.find("./data[@name='stylus2']/attribute[@name='tool']").attrib['value'], 'selectRegion')

            # Second run is a no-op (does not rewrite mtime).
            mtime = settings.stat().st_mtime_ns
            res2 = self.run_patcher(settings)
            self.assertEqual(res2.returncode, 0, res2.stderr)
            self.assertEqual(settings.stat().st_mtime_ns, mtime)


EAC_STUB = r'''
import json, os, pathlib, sys
name = pathlib.Path(sys.argv[0]).name
args = sys.argv[1:]
root = pathlib.Path(os.environ['TEST_ROOT'])
with (root / 'events').open('a') as f:
    f.write(json.dumps([name, *args]) + '\n')

if name == 'sbctl':
    if 'status' in args:
        print(f"Installed:\t✓ sbctl is installed")
        print(f"Setup Mode:\t{os.environ.get('STUB_SETUP_MODE', 'Disabled')}")
        print(f"Secure Boot:\t{os.environ.get('STUB_SECURE_BOOT', 'Enabled')}")
    elif 'export-enrolled-keys' in args:
        out_dir = pathlib.Path(args[args.index('--dir') + 1]) / 'DB'
        out_dir.mkdir(parents=True, exist_ok=True)
        if os.environ.get('STUB_CA_ENROLLED', '1') == '1':
            (out_dir / 'cachyos.der').write_bytes(pathlib.Path(os.environ['EAC_CA_DER']).read_bytes())
    elif 'list-files' in args:
        print(os.environ.get('STUB_SBCTL_FILES', ''))
    elif 'create-keys' in args:
        kdir = pathlib.Path(os.environ['EAC_SBCTL_DB_KEY']).parent
        kdir.mkdir(parents=True, exist_ok=True)
        pathlib.Path(os.environ['EAC_SBCTL_DB_KEY']).write_text('dummy-key')
        pathlib.Path(os.environ['EAC_SBCTL_DB_CERT']).write_text('dummy-cert')
elif name == 'sbverify':
    target = args[-1]
    if '--list' in args:
        count = int(os.environ.get('STUB_SIG_COUNT', '1'))
        for i in range(1, count + 1):
            print(f'signature {i}')
    elif '--cert' in args:
        cert = args[args.index('--cert') + 1]
        is_cachy = 'nixos-eac' in target or 'systemd-bootx64' in target or 'BOOTX64' in target or 'cachyos-eac' in target
        if cert == os.environ['EAC_CA']:
            sys.exit(0 if is_cachy else 1)
        sys.exit(1)
elif name == 'sbsign':
    pass
elif name == 'tpm2_eventlog':
    der_hex = pathlib.Path(os.environ['EAC_CA_DER']).read_bytes().hex()
    print('EventNum: 1')
    print('EventType: EV_EFI_VARIABLE_AUTHORITY')
    print(f'VariableData: "{"00" * 16}{der_hex}"')
elif name == 'systemctl':
    if args[:1] == ['list-unit-files']:
        print('easyanticheat_eos.socket enabled')
    elif args[:1] == ['is-active']:
        print('active')
'''


class EacScriptsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        for cmd in ['sbctl', 'sbverify', 'sbsign', 'tpm2_eventlog', 'systemctl']:
            p = self.bin / cmd
            p.write_text(f'#!{sys.executable}\n' + EAC_STUB)
            p.chmod(0o755)
        self.esp = self.root / 'boot'
        for rel in [
            'EFI/systemd/systemd-bootx64.efi',
            'EFI/BOOT/BOOTX64.EFI',
            'EFI/nixos-eac/vmlinuz',
            'EFI/nixos-eac/initrd',
            'EFI/nixos/normal-bzImage.efi',
            'EFI/nixos/cachyos-eac-bzImage.efi',
            'loader/entries/nixos-eac.conf',
        ]:
            p = self.esp / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text('stub')
        self.ca_crt = self.root / 'cachyos-eac-ca.crt'
        self.ca_der = self.root / 'cachyos-eac-ca.der'
        self.ca_crt.write_text('stub-pem')
        self.ca_der.write_bytes(b'stub-der-bytes')

        self.sys_root = self.root / 'sys'
        self.proc_root = self.root / 'proc'
        for rel, content in [
            ('class/tpm/tpm0/tpm_version_major', '2\n'),
            ('class/tpm/tpm0/pcr-sha256/0', '00\n'),
            ('kernel/security/lockdown', 'none [integrity] confidentiality\n'),
            ('kernel/security/lsm', 'landlock,lockdown,yama,integrity,bpf\n'),
            ('module/module/parameters/sig_enforce', 'Y\n'),
            ('kernel/btf/vmlinux', 'btf'),
            ('kernel/iommu_groups/0/type', 'DMA-FQ\n'),
            ('kernel/security/tpm0/binary_bios_measurements', 'log'),
        ]:
            p = self.sys_root / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(content)
        (self.proc_root / 'sys/kernel').mkdir(parents=True)
        (self.proc_root / 'sys/kernel/kexec_load_disabled').write_text('1\n')
        self.cmdline = self.proc_root / 'cmdline'
        self.cmdline.write_text(
            'init=/nix/store/x/init lockdown=integrity lsm=landlock,lockdown,yama,integrity,bpf '
            'iommu.passthrough=0 intel_iommu=on amd_iommu=on module.sig_enforce=1 '
            'sysctl.kernel.kexec_load_disabled=1\n'
        )
        self.cpuinfo = self.proc_root / 'cpuinfo'
        self.cpuinfo.write_text('vendor_id\t: AuthenticAMD\n')

        self.env = dict(
            os.environ,
            TEST_ROOT=str(self.root),
            PATH=f'{self.bin}:/usr/bin:/bin',
            EAC_ALLOW_NONROOT='1',
            EAC_ESP=str(self.esp),
            EAC_CA=str(self.ca_crt),
            EAC_CA_DER=str(self.ca_der),
            EAC_SYS_ROOT=str(self.sys_root),
            EAC_PROC_ROOT=str(self.proc_root),
            EAC_PROC_CMDLINE=str(self.cmdline),
            EAC_PROC_CPUINFO=str(self.cpuinfo),
            EAC_SBCTL_CUSTOM_DB=str(self.root / 'sbctl/custom/db/cachyos-eac-ca.der'),
            EAC_SBCTL_DB_KEY=str(self.root / 'sbctl/db/db.key'),
            EAC_SBCTL_DB_CERT=str(self.root / 'sbctl/db/db.pem'),
        )

    def run_eac_script(self, script_name, *args, extra_env=None):
        env = dict(self.env, **(extra_env or {}))
        return subprocess.run(
            ['bash', str(ROOT / 'nixos/scripts' / script_name), *args],
            env=env, capture_output=True, text=True,
        )

    def test_eac_status_passes_on_valid_eac_boot(self):
        res = self.run_eac_script('eac-status.sh', extra_env={'EAC_UNAME_R': '7.3.5-2-cachyos-eac'})
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn('All checks passed', res.stdout)
        self.assertIn('Measured boot (PCR 7) verified by CachyOS EAC CA', res.stdout)

    def test_eac_status_reports_boot_files_ready_on_normal_kernel(self):
        res = self.run_eac_script('eac-status.sh', extra_env={'EAC_UNAME_R': '7.3.5-cachyos'})
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn('Boot files are ready', res.stdout)

    def test_boot_once_eac_dry_run_verifies_and_prints_reboot(self):
        res = self.run_eac_script('boot-once.sh', 'eac', '--dry-run')
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn('systemctl reboot --boot-loader-entry=nixos-eac.conf', res.stdout)

    def test_boot_once_eac_rejects_double_signed_binary(self):
        res = self.run_eac_script('boot-once.sh', 'eac', '--dry-run', extra_env={'STUB_SIG_COUNT': '2'})
        self.assertNotEqual(res.returncode, 0)
        self.assertIn('has 2 signatures', res.stderr)

    def test_boot_once_normal_uses_recorded_generation(self):
        (self.esp / 'EFI/nixos-eac/normal-entry').write_text('nixos-generation-42.conf\n')
        res = self.run_eac_script('boot-once.sh', 'normal', '--dry-run')
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        self.assertIn('systemctl reboot --boot-loader-entry=nixos-generation-42.conf', res.stdout)

    def test_boot_once_requires_a_target(self):
        res = self.run_eac_script('boot-once.sh', '--dry-run')
        self.assertNotEqual(res.returncode, 0)

    def test_eac_enroll_ca_setup_mode_enrolls_without_firmware_builtin_and_skips_cachyos(self):
        res = self.run_eac_script(
            'eac-enroll-ca.sh', '--execute',
            extra_env={'STUB_SETUP_MODE': 'Enabled', 'STUB_SECURE_BOOT': 'Disabled', 'STUB_CA_ENROLLED': '0'},
        )
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        events = [json.loads(line) for line in (self.root / 'events').read_text().splitlines()]
        self.assertIn(['sbctl', 'enroll-keys', '--microsoft', '--custom'], events)
        signed = [e[-1] for e in events if e[0] == 'sbsign']
        self.assertEqual(signed, [str(self.esp / 'EFI/nixos/normal-bzImage.efi')])


class StartTests(unittest.TestCase):
    """What runs right before Zen and Noctalia start."""
    PICKED = """config_version = 20

[bar.default]
position = "bottom"

[wallpaper]
fill_mode = "fit"

[wallpaper.automation]
enabled = true
interval_seconds = 60

[wallpaper.default]
path = "/home/me/a.png"

[wallpaper.last]
path = "/home/me/a.png"

    [wallpaper.monitors."eDP-1"]
    path = "/home/me/a.png"

[[wallpaper.favorite]]
path = "/home/me/a.png"
"""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def run_script(self, name, variables, *args):
        # Same strictness as writeShellApplication.
        head = 'set -euo pipefail\n' + ''.join(f'{k}="{v}"\n' for k, v in variables.items())
        text = head + (ROOT / 'nixos/scripts' / name).read_text()
        env = {**os.environ, 'PATH': f"{self.root / 'bin'}:{os.environ['PATH']}"}
        res = subprocess.run(['bash', '-c', text, name, *args], text=True, capture_output=True, env=env)
        self.assertEqual(res.returncode, 0, res.stderr)
        return res

    def reset(self, declared='color:#0a0a0a'):
        self.run_script('wallpaper-reset.sh', {'state': self.root, 'declared': declared})
        return tomllib.loads((self.root / 'settings.toml').read_text())

    def test_saved_wallpaper_is_forgotten_and_other_settings_stay(self):
        saved = self.root / 'settings.toml'
        saved.write_text(self.PICKED)
        self.assertEqual(self.reset(), {
            'config_version': 20,
            'bar': {'default': {'position': 'bottom'}},
            'wallpaper': {
                'fill_mode': 'fit',
                'automation': {'interval_seconds': 60},
                'default': {}, 'last': {}, 'monitors': {'eDP-1': {}},
                'favorite': [{'path': '/home/me/a.png'}],
            },
        })
        self.assertEqual((self.root / 'settings.toml.before-wallpaper-reset').read_text(), self.PICKED)

    def test_wallpaper_picked_later_stays_until_the_declared_one_changes(self):
        saved = self.root / 'settings.toml'
        self.run_script('wallpaper-reset.sh', {'state': self.root, 'declared': 'color:#0a0a0a'})
        self.assertFalse(saved.exists())
        saved.write_text(self.PICKED)
        self.assertEqual(self.reset()['wallpaper']['default'], {'path': '/home/me/a.png'})
        self.assertEqual(self.reset('color:#111111')['wallpaper']['default'], {})

    def zen(self, *args, output='done'):
        tools = self.root / 'bin'
        tools.mkdir(exist_ok=True)
        # The real step only edits a file that exists; record whether it did.
        (self.root / 'apply').write_text(
            f'echo "apply $(cat {self.root}/profile/zen-sessions.jsonlz4)" >>{self.root}/events\necho "{output}"\n')
        for name, body in {'mozlz4a': 'cp "$1" "$2"', 'zen': f'echo "zen $*" >>{self.root}/events'}.items():
            (tools / name).write_text(f'#!/bin/sh\n{body}\n')
            (tools / name).chmod(0o755)
        (self.root / 'events').write_text('')
        self.run_script('zen-launch.sh', {
            'profile': self.root / 'profile', 'apply': self.root / 'apply', 'zen': tools / 'zen'}, *args)
        return (self.root / 'events').read_text().splitlines()

    def test_zen_gets_its_spaces_before_the_very_first_start_and_only_once(self):
        profile = self.root / 'profile'
        profile.mkdir()
        start = f'zen --profile {profile} https://example.org/'
        self.assertEqual(self.zen('https://example.org/'), ['apply {}', start])
        self.assertEqual(self.zen('https://example.org/'), [start])

    def test_zen_retries_after_a_skipped_or_failed_step(self):
        profile = self.root / 'profile'
        profile.mkdir()
        start = f'zen --profile {profile}'
        for output in ('Zen Browser appears to be running', 'Failed to update'):
            self.assertEqual(self.zen(output=output), ['apply {}', start])
        self.assertEqual(self.zen(), ['apply {}', start])

    def test_zen_is_left_alone_while_it_runs(self):
        profile = self.root / 'profile'
        profile.mkdir()
        with (profile / '.parentlock').open('w') as lock:
            fcntl.lockf(lock, fcntl.LOCK_EX)
            self.assertEqual(self.zen(), [f'zen --profile {profile}'])
        self.assertFalse((profile / 'zen-sessions.jsonlz4').exists())

    def test_another_zen_profile_is_respected(self):
        self.assertEqual(self.zen('-P', 'other'), ['zen -P other'])


if __name__ == '__main__':
    unittest.main(verbosity=2)
