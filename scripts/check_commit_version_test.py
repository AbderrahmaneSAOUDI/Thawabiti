"""Exercise the version check in a disposable Git repository."""

from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


CHECK = Path(__file__).resolve().with_name("check_commit_version.py")


class CommitVersionTest(unittest.TestCase):
    def setUp(self):
        fixture = TemporaryDirectory()
        self.addCleanup(fixture.cleanup)
        self.root = Path(fixture.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.invalid")
        self.git("config", "commit.gpgSign", "false")
        self.git("commit", "--allow-empty", "-m", "Before Flutter")
        self.manifest = self.root / "app/pubspec.yaml"
        self.manifest.parent.mkdir()
        self.stage("1.2.3+4")

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.root, check=True, capture_output=True)

    def stage(self, version):
        self.manifest.write_text(f"version: {version}\n", encoding="utf-8")
        self.git("add", "app/pubspec.yaml")

    def check(self, *args, valid=True):
        result = subprocess.run([sys.executable, CHECK, *args], cwd=self.root, capture_output=True)
        self.assertEqual(result.returncode, 0 if valid else 1, result.stderr)
        return result

    def test_staged_version_ignores_working_tree_and_build(self):
        self.manifest.write_text("version: 1.2.4+5\n", encoding="utf-8")
        self.check("--staged", "v1.2.3: ready")
        for subject in ("v1.2.4: unstaged", "v1.2.3+4: build", "v1.2.3: ", "missing"):
            with self.subTest(subject=subject):
                self.check("--staged", subject, valid=False)

    def test_history_uses_each_tree_and_accepts_repeats(self):
        self.git("commit", "-m", "v1.2.3: first")
        self.git("commit", "--allow-empty", "-m", "v1.2.3: same version")
        self.stage("1.3.4+4")
        self.git("commit", "-m", "v1.3.4: next")
        self.assertIn(b"3 checked, 1 before", self.check("--history", "HEAD").stdout)
        self.check("HEAD^")

    def test_bad_ancestor_is_detected_even_with_a_valid_tip(self):
        self.git("commit", "-m", "v1.0.5: stale")
        self.git("commit", "--allow-empty", "-m", "v1.2.3: valid")
        self.check("HEAD")
        self.assertIn(b"v1.0.5", self.check("--history", "HEAD", valid=False).stderr)

    def test_deleted_manifest_is_not_skipped(self):
        self.git("commit", "-m", "v1.2.3: first")
        self.git("rm", "app/pubspec.yaml")
        self.git("commit", "-m", "v1.2.3: removed")
        self.check("--history", "HEAD", valid=False)


if __name__ == "__main__":
    unittest.main()
