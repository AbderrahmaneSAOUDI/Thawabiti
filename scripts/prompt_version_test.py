"""Run from the repository root with python scripts/prompt_version_test.py."""

from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from prompt_version import prompt_version


class PromptVersionTest(unittest.TestCase):
    def setUp(self):
        fixture = TemporaryDirectory()
        self.addCleanup(fixture.cleanup)
        self.root = Path(fixture.name)
        self.path = self.root / "app/pubspec.yaml"
        self.path.parent.mkdir()
        self.original = b"\xef\xbb\xbfname: sample\r\nversion: 1.0.2+1  # Android\r\n"
        self.path.write_bytes(self.original)
        self.instant = datetime(2026, 11, 25, 23, tzinfo=timezone.utc)

    def complete(self, request, **kwargs):
        return prompt_version(self.root, request, instant=self.instant, complete=True, **kwargs)

    def preview(self, request):
        return prompt_version(self.root, request, instant=self.instant)

    def test_berlin_midnight_and_manifest_bytes(self):
        self.instant = datetime(2026, 11, 25, 22, 59, tzinfo=timezone.utc)
        self.assertEqual(self.preview("one"), "1.0.3+1")
        self.instant = self.instant.replace(hour=23, minute=0)
        self.assertEqual(self.complete("one"), "1.1.3+1")
        self.assertEqual(self.path.read_bytes(), self.original.replace(b"1.0.2+1", b"1.1.3+1"))
        self.instant = self.instant.replace(day=26)
        self.assertEqual(self.complete("two"), "1.2.4+1")

    def test_release_stop_retries_and_separate_identical_submissions(self):
        # Both submissions can have the same text. Only the host ID is supplied.
        version = self.preview("submission-1")
        self.assertFalse((self.root / ".agents").exists())
        self.assertEqual(self.complete("submission-1", expect=version), version)
        self.assertEqual(self.complete("submission-1"), version)
        self.assertEqual(self.complete("submission-2"), "1.1.4+1")
        snapshot = self.path.read_bytes()
        self.assertEqual(self.complete("submission-1"), version)
        self.assertEqual(self.path.read_bytes(), snapshot)
        with self.assertRaisesRegex(ValueError, "already counted"):
            self.complete("submission-1", expect=version)
        self.assertEqual(self.path.read_bytes(), snapshot)

    def test_summer_time_and_separate_android_build(self):
        self.path.write_text("version: 7.100.99+42\n", encoding="utf-8")
        self.instant = datetime(2027, 6, 1, 22, 0, tzinfo=timezone.utc)
        self.assertEqual(self.complete("summer"), "7.189.100+42")

    def test_stale_release_preview(self):
        preview = self.preview("release")
        self.complete("other")
        with self.assertRaisesRegex(ValueError, "Stale preview"):
            self.complete("release", expect=preview)
        self.assertEqual(self.complete("release", expect=self.preview("release")), "1.1.4+1")

    def test_invalid_versions_leave_fixture_untouched(self):
        for invalid in (b"version: 1.2.3", b"version: 1.2.3+4 extra", b"name: sample",
                        b"version: 1.0.2+1\nversion: bad", b"version: 1.0.2+1\n'version': 5"):
            with self.subTest(invalid=invalid):
                self.path.write_bytes(invalid)
                with self.assertRaises(ValueError):
                    self.complete("one")
                self.assertEqual(self.path.read_bytes(), invalid)
                self.assertFalse((self.root / ".agents").exists())

    def test_missing_manifest(self):
        self.path.unlink()
        for action in (self.preview, self.complete):
            with self.assertRaises(FileNotFoundError):
                action("one")
        self.assertFalse(self.path.exists())
        self.assertFalse((self.root / ".agents").exists())

    def test_interrupted_replace_and_retry(self):
        with patch("prompt_version.os.replace", side_effect=OSError("interrupted")):
            with self.assertRaises(OSError):
                self.complete("one")
        self.assertEqual(self.path.read_bytes(), self.original)
        self.assertEqual(self.preview("two"), "1.1.4+1")
        self.assertEqual(self.complete("two"), "1.1.4+1")
        self.assertEqual(self.complete("one"), "1.1.3+1")

    def test_interruption_after_replace(self):
        from os import replace

        def interrupted(source, destination):
            replace(source, destination)
            raise OSError("interrupted")

        with patch("prompt_version.os.replace", side_effect=interrupted):
            with self.assertRaises(OSError):
                self.complete("one")
        snapshot = self.path.read_bytes()
        self.assertEqual(self.complete("one"), "1.1.3+1")
        self.assertEqual(self.path.read_bytes(), snapshot)

    def test_concurrent_events(self):
        with ThreadPoolExecutor(max_workers=4) as pool:
            versions = list(pool.map(self.complete, ("one", "two", "one", "two")))
        self.assertEqual(versions[:2], versions[2:])
        self.assertEqual(set(versions), {"1.1.3+1", "1.1.4+1"})
        self.assertIn(b"version: 1.1.4+1 ", self.path.read_bytes())


if __name__ == "__main__":
    unittest.main()
