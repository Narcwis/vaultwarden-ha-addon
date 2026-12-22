import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1] / 'vaultwarden' / 'rootfs'


class OptionTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name)
        self.options = self.path / 'options.json'
        self.config = self.path / 'config.json'
        self.copy = self.path / 'effective.json'
        stub = self.path / 'vaultwarden'
        stub.write_text('#!/bin/sh\nenv\n')
        stub.chmod(0o755)
        script = (ROOT / 'entrypoint.sh').read_text()
        for old, new in [('/data/options.json', self.options),
                         ('/data/config.json', self.config),
                         ('/tmp/vaultwarden-addon-config.json', self.copy),
                         ('/filter-admin-config.awk', ROOT / 'filter-admin-config.awk'),
                         ('exec /vaultwarden', 'exec ' + str(stub))]:
            script = script.replace(old, str(new))
        self.script = self.path / 'entrypoint.sh'
        self.script.write_text(script)

    def start(self, signups, disabled):
        self.options.write_text(json.dumps({'signups_allowed': signups,
                                            'disable_admin_panel': disabled,
                                            'admin_token': 'option-token'}))
        return subprocess.run(['sh', str(self.script)], text=True, capture_output=True,
                              env={**os.environ, 'ADMIN_TOKEN': 'inherited',
                                   'DISABLE_ADMIN_TOKEN': 'true'})

    def test_signup_option_overrides_saved_value_with_either_admin_state(self):
        for allowed in (False, True):
            for disabled in (False, True):
                with self.subTest(allowed=allowed, disabled=disabled):
                    original = {'signups_allowed': not allowed, 'admin_token': 'saved-token',
                                'nested': {'signups_allowed': 'keep', 'items': ['a,b', '"']}}
                    self.config.write_text(json.dumps(original))
                    result = self.start(allowed, disabled)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertIn(f'SIGNUPS_ALLOWED={str(allowed).lower()}\n', result.stdout)
                    saved = json.loads(self.config.read_text())
                    self.assertNotIn('signups_allowed', saved)
                    self.assertEqual(saved['admin_token'], 'saved-token')
                    self.assertEqual(saved['nested'], original['nested'])
                    if disabled:
                        effective = json.loads(self.copy.read_text())
                        self.assertNotIn('admin_token', effective)
                        self.assertIn('DISABLE_ADMIN_TOKEN=false\n', result.stdout)
                    else:
                        self.assertIn('ADMIN_TOKEN=option-token\n', result.stdout)

    def test_no_saved_config_and_invalid_saved_config(self):
        self.assertEqual(self.start(False, True).returncode, 0)
        self.assertEqual(json.loads(self.copy.read_text()), {})
        self.config.write_text('{"nested": [}')
        self.assertNotEqual(self.start(False, False).returncode, 0)
        self.assertEqual(self.config.read_text(), '{"nested": [}')


if __name__ == '__main__':
    unittest.main()
