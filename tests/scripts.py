#!/usr/bin/env python3
"""Exercise power-policy, doctor and shared Zsh notification helpers in isolation."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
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


if __name__ == '__main__':
    unittest.main(verbosity=2)
