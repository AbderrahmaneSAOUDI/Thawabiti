"""Test versioned Git subjects and per-commit increments in isolated repositories."""
import contextlib
import io
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import check_commit_version as checker


class CommitVersionTest(unittest.TestCase):
    def setUp(self):
        self.tmp = TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        old = os.getcwd()
        os.chdir(self.tmp.name)
        self.addCleanup(os.chdir, old)
        self.git('init', '-q')
        self.git('config', 'user.name', 'Test')
        self.git('config', 'user.email', 'test@example.invalid')
        self.git('commit', '--allow-empty', '-m', 'before')
        self.manifest = Path('app/pubspec.yaml')
        self.manifest.parent.mkdir()
        self.stage('1.2.3+1')
        self.git('commit', '-m', 'v1.2.3: anchor')
        for attr, value in [('TRANSITION', self.git('rev-parse', 'HEAD')), ('TRANSITION_POSITION', 2), ('PRE_MANIFEST', 1)]:
            item = patch.object(checker, attr, value)
            item.start()
            self.addCleanup(item.stop)

    def git(self, *args):
        return subprocess.check_output(['git', *args], stderr=subprocess.PIPE).decode().strip()

    def stage(self, version):
        self.manifest.write_text(f'version: {version}\n')
        self.git('add', 'app/pubspec.yaml')

    def audit(self):
        with contextlib.redirect_stdout(io.StringIO()):
            checker.audit('HEAD', True)

    def test_sequential_subject_and_manifest(self):
        for version in ('1.2.4', '1.2.5', '1.3.6'):
            self.stage(version + '+1')
            self.git('commit', '-m', f'v{version}: change')
        self.audit()

    def test_history_process_count_is_independent_of_length(self):
        def count():
            with patch.object(subprocess, 'check_output', wraps=subprocess.check_output) as calls:
                self.audit()
                return calls.call_count

        before = count()
        for patch_number in range(4, 9):
            self.stage(f'1.2.{patch_number}+1')
            self.git('commit', '-m', f'v1.2.{patch_number}: تغيير')
        self.assertEqual(count(), before)

    def test_duplicate_and_gap_rejected(self):
        for version in ('1.2.3', '1.2.5'):
            with self.subTest(version=version):
                self.stage(version + '+1')
                self.git('commit', '--allow-empty', '-m', f'v{version}: change')
                with self.assertRaises(ValueError):
                    self.audit()
                self.git('reset', '--hard', 'HEAD^')

    def test_counter_and_wrong_version_rejected(self):
        blob = b'version: 1.2.4+1\n'
        checker.check_subject('v1.2.4: correct', blob)
        for subject in ('C0004 | v1.2.4: bad', 'v1.2.3: bad', 'v1.2.4+1: bad', 'v1.2.4: '):
            with self.subTest(subject=subject), self.assertRaises(ValueError):
                checker.check_subject(subject, blob)

    def test_staged_checks_index_and_increment(self):
        self.stage('1.2.4+1')
        self.manifest.write_text('version: 9.9.9+1\n')
        with patch('sys.argv', ['check', '--staged', 'v1.2.4: valid']):
            checker.main()
        with patch('sys.argv', ['check', '--staged', 'v9.9.9: wrong']), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            checker.main()
        self.stage('1.2.6+1')
        with patch('sys.argv', ['check', '--staged', 'v1.2.6: gap']), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            checker.main()

    def test_next(self):
        with patch('sys.argv', ['check', '--next']), contextlib.redirect_stdout(io.StringIO()) as out:
            checker.main()
        self.assertEqual(out.getvalue().strip(), '1.2.4')

    def test_missing_anchor_rejected(self):
        with patch.object(checker, 'TRANSITION', '0' * 40), self.assertRaises(ValueError):
            self.audit()

    def test_shallow_history_rejected(self):
        original = checker.git
        def fake(*args):
            return b'true\n' if args == ('rev-parse', '--is-shallow-repository') else original(*args)
        with patch.object(checker, 'git', side_effect=fake), self.assertRaises(ValueError):
            self.audit()

    def test_deleted_manifest_rejected(self):
        self.git('rm', 'app/pubspec.yaml')
        self.git('commit', '-m', 'v1.2.4: deleted')
        with self.assertRaises(ValueError):
            self.audit()

    def test_invalid_ancestor_rejected(self):
        self.stage('1.2.4+1')
        self.git('commit', '-m', 'v1.2.9: incorrect')
        self.stage('1.2.5+1')
        self.git('commit', '-m', 'v1.2.5: correct')
        with self.assertRaises(ValueError):
            self.audit()

    def test_nonlinear_history_rejected(self):
        primary = self.git('branch', '--show-current')
        self.git('checkout', '-b', 'side', '-q')
        self.git('commit', '--allow-empty', '-m', 'side')
        self.git('checkout', '-q', primary)
        self.git('commit', '--allow-empty', '-m', 'main')
        self.git('merge', '--no-ff', 'side', '-m', 'merge')
        with self.assertRaises(ValueError):
            self.audit()


if __name__ == '__main__':
    unittest.main()
