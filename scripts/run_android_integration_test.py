#!/usr/bin/env python3
"""Unit tests for scripts/run_android_integration.py safety guards."""

from __future__ import annotations

import unittest

import run_android_integration as runner


class RunAndroidIntegrationTest(unittest.TestCase):
    def test_command_always_uses_integration_flavor(self) -> None:
        cmd = runner.build_flutter_test_command(
            "device-1", "app/integration_test/storage_test.dart"
        )
        self.assertEqual(
            cmd,
            [
                "flutter",
                "test",
                "--flavor",
                "integration",
                "-d",
                "device-1",
                "-r",
                "expanded",
                "integration_test/storage_test.dart",
            ],
        )

    def test_rejects_non_integration_targets(self) -> None:
        with self.assertRaises(ValueError):
            runner.build_flutter_test_command("device-1", "test/main_test.dart")

    def test_rejects_production_package_id(self) -> None:
        with self.assertRaises(ValueError):
            runner.verify_package_id_isolated("com.saoudi.thawabiti")
        with self.assertRaises(ValueError):
            runner.verify_package_id_isolated("com.saoudi.thawabiti.debug")
        runner.verify_package_id_isolated("com.saoudi.thawabiti.integration")

    def test_detects_uninstall_and_db_modification(self) -> None:
        before = runner.PackageSnapshot(
            installed=True,
            user_id="10823",
            first_install_time="2026-12-22 16:08:25",
            version_name="1.28.58",
            version_code="1",
            db_digest="abc",
        )
        self.assertEqual(runner.compare_snapshots(before, before), [])
        self.assertTrue(
            runner.compare_snapshots(
                before, runner.PackageSnapshot(installed=False)
            )
        )
        changed = runner.PackageSnapshot(
            installed=True,
            user_id="10823",
            first_install_time="2026-12-22 16:08:25",
            version_name="1.28.58",
            version_code="1",
            db_digest="xyz",
        )
        self.assertEqual(
            runner.compare_snapshots(before, changed),
            ["Personal package SQLite database digest changed."],
        )

    def test_parses_dumpsys_installed_and_missing(self) -> None:
        missing = runner.parse_dumpsys_package(
            "Unable to find package: com.saoudi.thawabiti\n"
        )
        self.assertFalse(missing.installed)

        present = runner.parse_dumpsys_package(
            "    userId=10823\n"
            "    versionCode=1 minSdk=24 targetSdk=36\n"
            "    versionName=1.28.58\n"
            "    firstInstallTime=2026-12-22 16:08:25\n"
        )
        self.assertTrue(present.installed)
        self.assertEqual(present.user_id, "10823")
        self.assertEqual(present.version_name, "1.28.58")
        self.assertEqual(present.version_code, "1")


if __name__ == "__main__":
    unittest.main()
