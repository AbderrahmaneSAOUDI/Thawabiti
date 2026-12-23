"""Exercise historical and numbered commit checks in isolated repositories."""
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
        self.old = os.getcwd()
        os.chdir(self.tmp.name)
        self.addCleanup(os.chdir, self.old)
        self.git('init', '-q')
        self.git('config', 'user.name', 'Test')
        self.git('config', 'user.email', 'test@example.invalid')
        self.git('config', 'commit.gpgSign', 'false')
        self.git('commit', '--allow-empty', '-m', 'before')
        self.manifest = Path('app/pubspec.yaml')
        self.manifest.parent.mkdir()
        self.stage('1.2.3+4')
        self.git('commit', '-m', 'v1.2.3: first')
        self.git('commit', '--allow-empty', '-m', 'v1.2.3: same')
        self.anchor = self.output('rev-parse', 'HEAD')
        self.anchor_patch = patch.object(checker, 'TRANSITION', self.anchor)
        self.position_patch = patch.object(checker, 'TRANSITION_POSITION', 3)
        self.pre_patch = patch.object(checker, 'PRE_MANIFEST', 1)
        for p in (self.anchor_patch, self.position_patch, self.pre_patch):
            p.start()
            self.addCleanup(p.stop)

    def git(self, *args):
        return subprocess.run(['git', *args], check=True, capture_output=True)

    def output(self, *args):
        return self.git(*args).stdout.decode().strip()

    def stage(self, version):
        self.manifest.write_text(f'version: {version}\n', encoding='utf-8')
        self.git('add', 'app/pubspec.yaml')

    def audit(self, rev='HEAD', history=True):
        with contextlib.redirect_stdout(io.StringIO()) as output:
            checker.audit(rev, history)
        return output.getvalue()

    def commit(self, subject):
        self.git('commit', '--allow-empty', '-m', subject)

    def test_legacy_and_transition(self):
        output = self.audit()
        self.assertIn('Pre-Manifest Commits: 1', output)
        self.assertIn('Legacy Versioned Commits: 2', output)
        self.assertIn('Next Expected Commit Number: C0004', output)
        self.audit('HEAD^', False)

    def test_staged_reads_index_not_worktree(self):
        self.stage('1.2.4+5')
        self.manifest.write_text('version: 8.8.8+1\n')
        checker.check_subject('C0004 | v1.2.4: valid', checker.git('cat-file', 'blob', ':app/pubspec.yaml'), 4)
        for subject in ('C0004 | v8.8.8: bad', 'C0004 | v1.2.4+5: bad', 'C0004 | v1.2.4: ', 'C0005 | v1.2.4: skip', 'C004 | v1.2.4: pad', 'v1.2.4: legacy', 'C0004 / v1.2.4: bad', 'C0000 | v1.2.4: zero'):
            with self.subTest(subject=subject), self.assertRaises(ValueError):
                checker.check_subject(subject, checker.git('cat-file', 'blob', ':app/pubspec.yaml'), 4)

    def test_sequence_and_same_versions(self):
        self.commit('C0004 | v1.2.3: first numbered')
        self.commit('C0005 | v1.2.3: same version')
        self.assertIn('New Numbered Commits: 2', self.audit())
        self.audit('HEAD^', False)

    def test_detect_old_subject_duplicate_and_gaps(self):
        for wrong in ('v1.2.3: old', 'C0003 | v1.2.3: duplicate', 'C0005 | v1.2.3: gap'):
            with self.subTest(wrong=wrong):
                self.commit(wrong)
                with self.assertRaises(ValueError): self.audit()
                self.git('reset', '--soft', 'HEAD^')

    def test_wrong_ancestor_with_valid_tip(self):
        self.commit('C0005 | v1.2.3: wrong')
        self.commit('C0005 | v1.2.3: valid tip')
        self.audit('HEAD', False)
        with self.assertRaises(ValueError): self.audit()

    def test_deleted_manifest_rejected(self):
        self.git('rm', 'app/pubspec.yaml')
        self.git('commit', '-m', 'C0004 | v1.2.3: deleted')
        with self.assertRaises(ValueError): self.audit()

    def test_missing_anchor_and_wrong_position(self):
        with patch.object(checker, 'TRANSITION', '0' * 40), self.assertRaises(ValueError): self.audit()
        with patch.object(checker, 'TRANSITION_POSITION', 4), self.assertRaises(ValueError): self.audit()

    def test_non_linear_history_rejected(self):
        primary = self.output('branch', '--show-current')
        self.git('checkout', '-b', 'side', '-q')
        self.commit('side')
        self.git('checkout', '-q', primary)
        self.commit('main')
        self.git('merge', '--no-ff', 'side', '-m', 'merge')
        with self.assertRaises(ValueError): self.audit()

    def test_legacy_wrong_version_rejected(self):
        self.commit('v7.8.9: wrong legacy')
        new_anchor = self.output('rev-parse', 'HEAD')
        with patch.object(checker, 'TRANSITION', new_anchor), patch.object(checker, 'TRANSITION_POSITION', 4):
            with self.assertRaises(ValueError): self.audit()

    def test_commits_use_each_manifest_tree(self):
        self.stage('2.3.4+9')
        self.git('commit', '-m', 'C0004 | v2.3.4: changed')
        self.commit('C0005 | v2.3.4: repeated')
        self.audit('HEAD^', False)
        self.audit('HEAD', True)
        with self.assertRaises(ValueError): checker.check_subject('C0004 | v1.2.3: stale', checker.git('cat-file', 'blob', 'HEAD^:app/pubspec.yaml'), 4)

    def test_actual_staged_entrypoint_and_next(self):
        self.stage('1.2.4+5')
        self.manifest.write_text('version: 9.9.9+1\n', encoding='utf-8')
        with patch('sys.argv', ['check', '--staged', 'C0004 | v1.2.4: staged']):
            checker.main()
        with patch('sys.argv', ['check', '--staged', 'C0005 | v1.2.4: skipped']), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            checker.main()
        with patch('sys.argv', ['check', '--next']), contextlib.redirect_stdout(io.StringIO()) as out:
            checker.main()
        self.assertEqual(out.getvalue().strip(), 'C0004')

    def test_number_width_transition(self):
        blob = b'version: 1.2.3+1\n'
        checker.check_subject('C9999 | v1.2.3: last', blob, 9999)
        checker.check_subject('C10000 | v1.2.3: next', blob, 10000)
        with self.assertRaises(ValueError): checker.check_subject('C010000 | v1.2.3: wrong', blob, 10000)

    def test_shallow_rejected(self):
        original = checker.git
        def fake(*args):
            return b'true\n' if args == ('rev-parse', '--is-shallow-repository') else original(*args)
        with patch.object(checker, 'git', side_effect=fake), self.assertRaises(ValueError): self.audit()


if __name__ == '__main__':
    unittest.main()
