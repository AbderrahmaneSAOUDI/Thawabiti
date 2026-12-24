"""Exercise the local sidecars without a model request."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from session_snapshot import snapshot

ROOT = Path(__file__).resolve().parents[1]


class AgentToolsTest(unittest.TestCase):
    def brief(self, code):
        return subprocess.run([sys.executable, ROOT / 'scripts/brief.py',
                               sys.executable, '-c', code], capture_output=True)

    def test_success_is_bounded(self):
        result = self.brief("print('x' * 1000000); print('ok')")
        self.assertEqual(result.returncode, 0)
        self.assertLess(len(result.stdout), 3300)
        self.assertTrue(result.stdout.strip().endswith(b'ok'))

    def test_clipped_failure_retains_evidence(self):
        result = self.brief("import sys; print('first' + 'x'*5000, flush=True); "
                            "print('failed', file=sys.stderr); sys.exit(7)")
        self.assertEqual(result.returncode, 7)
        self.assertIn(b'failed', result.stdout)
        path = Path(result.stdout.decode().split('full log: ')[1].strip()[:-1])
        self.addCleanup(path.unlink)
        self.assertTrue(path.read_bytes().startswith(b'first'))

    def test_snapshot_does_not_inject_names(self):
        with tempfile.TemporaryDirectory() as tmp:
            def git(*args):
                subprocess.run(['git', *args], cwd=tmp, check=True, capture_output=True)
            git('init')
            git('-c', 'user.name=Test', '-c', 'user.email=t@example.invalid',
                'commit', '--allow-empty', '-m', 'private')
            Path(tmp, 'private').touch()
            summary = snapshot(Path(tmp))
            self.assertIn('1 status', summary)
            self.assertNotIn('private', summary)

    @unittest.skipIf(sys.platform == 'win32', 'Fedora shell command')
    def test_hook_from_subdirectory(self):
        config = json.loads((ROOT / '.codex/hooks.json').read_text())
        command = config['hooks']['SessionStart'][0]['hooks'][0]['command']
        for source in ('startup', 'resume', 'compact'):
            output = subprocess.check_output(
                ['sh', '-c', command], input=json.dumps({'source': source}),
                text=True, cwd=ROOT / 'app')
            if source == 'compact':
                self.assertEqual(output, '')
            else:
                hook = json.loads(output)['hookSpecificOutput']
                self.assertEqual(hook['hookEventName'], 'SessionStart')
                self.assertIn('app/lib', hook['additionalContext'])


if __name__ == "__main__":
    unittest.main()
