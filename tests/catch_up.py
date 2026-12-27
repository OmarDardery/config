#!/usr/bin/env python3
"""Run the weekly catch-up against real Git repositories and a fake Nix."""
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
PINS = 'nixos/pkgs/cachyos-eac.json'
STUB = r'''
import os, pathlib, subprocess, sys, time
name = pathlib.Path(sys.argv[0]).name
args = sys.argv[1:]
root = pathlib.Path(os.environ['TEST_ROOT'])
with (root/'events').open('a') as f: f.write(' '.join([name, *args])+'\n')
if name == 'id': print(1000)
elif name == 'uname': print(os.environ.get('TEST_KERNEL', '7.0.0-cachyos'))
elif name == 'runuser': sys.exit(subprocess.run(args[args.index('--')+1:]).returncode)
elif name == 'pgrep': sys.exit(0 if (root/'gaming').exists() else 1)
elif name == 'nix' and 'build' in args:
    if (root/'unplug').exists():
        (root/'power/ACAD/online').write_text('0'); time.sleep(30)
    if (root/'build-fails').exists(): sys.exit(1)
    link = pathlib.Path(args[args.index('--out-link')+1])
    link.unlink(missing_ok=True); link.symlink_to(root/'new')
elif name == 'nix-env':
    link = pathlib.Path(args[args.index('--profile')+1])
    link.unlink(); link.symlink_to(args[-1])
'''


class CatchUp(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for name in ['bin', 'run', 'state', 'local', 'power/ACAD', 'power/BAT1']:
            (self.root/name).mkdir(parents=True)
        (self.root/'local/local-profile.nix').write_text('{ }')
        (self.root/'power/ACAD/type').write_text('Mains\n'); self.power(1)
        (self.root/'power/BAT1/type').write_text('Battery\n')
        for name in ['id', 'uname', 'runuser', 'pgrep', 'nix', 'nix-env', 'notify-send']:
            path = self.root/'bin'/name
            path.write_text(f'#!{sys.executable}\n'+STUB); path.chmod(0o755)
        for name in ['old', 'new']: self.system(name)
        (self.root/'profile').symlink_to(self.root/'old')
        bus = socket.socket(socket.AF_UNIX); self.addCleanup(bus.close)
        cwd = os.getcwd(); os.chdir(self.root/'run'); bus.bind('bus'); os.chdir(cwd)
        self.env = dict(
            os.environ, TEST_ROOT=str(self.root), PATH=f"{self.root/'bin'}:{os.environ['PATH']}",
            CATCH_UP_USER='tester', CATCH_UP_CHECKOUT=str(self.root/'config'),
            CATCH_UP_URL=str(self.root/'github'), CATCH_UP_HOST='nixos',
            CATCH_UP_LOCAL_FILES=str(self.root/'local'), CATCH_UP_PROFILE=str(self.root/'profile'),
            CATCH_UP_BOOTED=str(self.root/'old'), CATCH_UP_RUNTIME_DIR=str(self.root/'run'),
            CATCH_UP_POLL='0.2', STATE_DIRECTORY=str(self.root/'state'),
            POWER_SUPPLY_DIR=str(self.root/'power'), GIT_CONFIG_GLOBAL='/dev/null',
            GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@localhost',
            GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@localhost')
        self.git('init', '-q', '-b', 'main', str(self.root/'github'), cwd=self.root)
        self.push('flake.lock', '1'); self.push(PINS, '1')
        self.git('clone', '-q', str(self.root/'github'), str(self.root/'config'), cwd=self.root)

    def power(self, online): (self.root/'power/ACAD/online').write_text(f'{online}\n')

    def system(self, name, kernel='6'):
        root = self.root/name; shutil.rmtree(root, ignore_errors=True)
        for variant in [root, root/'specialisation/eac']:
            (variant/'bin').mkdir(parents=True)
            for part in ['kernel', 'kernel-modules']: (variant/part).symlink_to(f'/{part}-{kernel}')
            script = variant/'bin/switch-to-configuration'
            script.write_text(f'#!/bin/sh\necho "activate {variant.relative_to(self.root)} $1" >> "$TEST_ROOT/events"\n'
                              f'[ ! -e "{root}/broken" ]\n'); script.chmod(0o755)

    def git(self, *args, cwd=None):
        return subprocess.run(['git', *args], cwd=cwd or self.root/'config', env=self.env,
                              check=True, capture_output=True, text=True).stdout.strip()

    def push(self, name, text):
        path = self.root/'github'/name; path.parent.mkdir(parents=True, exist_ok=True); path.write_text(text)
        self.git('add', '.', cwd=self.root/'github'); self.git('commit', '-qm', name, cwd=self.root/'github')

    def run_once(self):
        (self.root/'events').write_text('')
        script = 'set -euo pipefail\n'+(ROOT/'nixos/scripts/config-catch-up.sh').read_text()
        result = subprocess.run(['bash', '-c', script], env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout+result.stderr)
        return (self.root/'events').read_text()

    def assertUntouched(self, events):
        self.assertNotIn('activate', events)
        self.assertEqual((self.root/'profile').readlink(), self.root/'old')

    def test_applies_the_weekly_update_once(self):
        self.push('flake.lock', '2')
        (self.root/'config'/PINS).write_text('rewritten by build')
        events = self.run_once()
        self.assertIn('activate new switch', events)
        self.assertIn('System updated', events)
        self.assertEqual((self.root/'profile').readlink(), self.root/'new')
        self.assertEqual((self.root/'config/flake.lock').read_text(), '2')
        self.assertEqual(self.git('status', '--porcelain'), '')
        self.assertTrue((self.root/'state/source/nixos/local-profile.nix').exists())
        self.assertNotIn('nix ', self.run_once())

    def test_new_kernel_waits_for_a_restart(self):
        self.push('flake.lock', '2'); self.system('new', kernel='7')
        events = self.run_once()
        self.assertIn('activate new boot', events)
        self.assertNotIn('switch\n', events)
        self.assertIn('Restart', events)

    def test_eac_session_stays_on_its_variant(self):
        self.push('flake.lock', '2'); self.env['TEST_KERNEL'] = '7.0.0-cachyos-eac'
        self.assertIn('activate new/specialisation/eac switch', self.run_once())

    def test_waits_on_battery_and_during_games(self):
        self.push('flake.lock', '2')
        self.power(0); self.assertUntouched(self.run_once())
        self.power(1); (self.root/'gaming').touch(); self.assertUntouched(self.run_once())
        (self.root/'gaming').unlink(); (self.root/'run/power-policy-gaming').touch()
        self.assertUntouched(self.run_once())

    def test_unplugging_stops_the_build(self):
        self.push('flake.lock', '2'); (self.root/'unplug').touch()
        events = self.run_once()
        self.assertUntouched(events); self.assertNotIn('notify-send', events)

    def test_local_changes_pause_it_with_one_notice(self):
        self.push('flake.lock', '2'); (self.root/'config/flake.lock').write_text('mine')
        events = self.run_once()
        self.assertUntouched(events); self.assertIn('Update paused', events)
        self.assertNotIn('notify-send', self.run_once())
        self.assertEqual((self.root/'config/flake.lock').read_text(), 'mine')

    def test_local_commits_pause_it(self):
        self.push('flake.lock', '2')
        self.git('commit', '-q', '--allow-empty', '-m', 'mine')
        self.assertIn('Update paused', self.run_once())

    def test_other_changes_on_main_are_left_to_the_user(self):
        self.push('flake.nix', 'new feature'); self.push('flake.lock', '2')
        events = self.run_once()
        self.assertUntouched(events); self.assertIn('New config on GitHub', events)

    def test_failed_build_keeps_the_system_and_is_not_repeated(self):
        self.push('flake.lock', '2'); (self.root/'build-fails').touch()
        events = self.run_once()
        self.assertUntouched(events); self.assertIn('Update failed', events)
        self.assertNotIn('nix ', self.run_once())

    def test_failed_switch_goes_back(self):
        self.push('flake.lock', '2'); (self.root/'new/broken').touch()
        events = self.run_once()
        self.assertLess(events.index('activate new switch'), events.index('activate old switch'))
        self.assertIn('Update failed', events)
        self.assertEqual((self.root/'profile').readlink(), self.root/'old')
        self.assertEqual((self.root/'config/flake.lock').read_text(), '1')

    def test_notice_waits_for_a_login(self):
        self.push('flake.lock', '2'); (self.root/'run/bus').unlink()
        self.assertNotIn('notify-send', self.run_once())
        self.assertTrue((self.root/'state/notice').exists())


if __name__ == '__main__': unittest.main()
