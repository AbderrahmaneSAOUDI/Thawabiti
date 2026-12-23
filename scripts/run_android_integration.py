#!/usr/bin/env python3
"""Run Android integration tests strictly inside com.saoudi.thawabiti.integration.

Protects the personal app package (com.saoudi.thawabiti) and its local SQLite
database from being uninstalled, overwritten, or wiped during testing.
"""

from __future__ import annotations

import argparse
import hashlib
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

PROD_PACKAGE = "com.saoudi.thawabiti"
INTEGRATION_PACKAGE = "com.saoudi.thawabiti.integration"
INTEGRATION_FLAVOR = "integration"
REPO_ROOT = Path(__file__).resolve().parent.parent
APP_DIR = REPO_ROOT / "app"


@dataclass(frozen=True)
class PackageSnapshot:
    installed: bool
    user_id: str | None = None
    first_install_time: str | None = None
    version_name: str | None = None
    version_code: str | None = None
    db_digest: str | None = None


def build_flutter_test_command(device_id: str, target: str) -> list[str]:
    normalized = target.replace("\\", "/")
    if normalized.startswith("app/"):
        normalized = normalized[4:]
    if not normalized.startswith("integration_test/") or not normalized.endswith(
        "_test.dart"
    ):
        raise ValueError(
            "Target must be an integration_test/*_test.dart file."
        )
    return [
        "flutter",
        "test",
        "--flavor",
        INTEGRATION_FLAVOR,
        "-d",
        device_id,
        "-r",
        "expanded",
        normalized,
    ]


def verify_package_id_isolated(package_id: str) -> None:
    if package_id == PROD_PACKAGE or not package_id.endswith(".integration"):
        raise ValueError(
            f"Refusing unsafe integration package ID: {package_id!r}. "
            f"Expected {INTEGRATION_PACKAGE!r}."
        )


def parse_dumpsys_package(output: str) -> PackageSnapshot:
    if "Unable to find package:" in output or not output.strip():
        return PackageSnapshot(installed=False)

    def _find(pattern: str) -> str | None:
        match = re.search(pattern, output)
        return match.group(1) if match else None

    user_id = _find(r"\buserId=(\d+)")
    first_install = _find(r"\bfirstInstallTime=([^\r\n]+)")
    version_name = _find(r"\bversionName=([^\s\r\n]+)")
    version_code = _find(r"\bversionCode=(\d+)")
    if not any([user_id, first_install, version_name, version_code]):
        return PackageSnapshot(installed=False)
    return PackageSnapshot(
        installed=True,
        user_id=user_id,
        first_install_time=first_install.strip() if first_install else None,
        version_name=version_name,
        version_code=version_code,
    )


def compare_snapshots(before: PackageSnapshot, after: PackageSnapshot) -> list[str]:
    errors: list[str] = []
    if before.installed and not after.installed:
        errors.append(
            f"Personal package {PROD_PACKAGE} was uninstalled during testing."
        )
        return errors
    if not before.installed:
        return errors
    if before.user_id != after.user_id:
        errors.append("Personal package userId changed.")
    if before.first_install_time != after.first_install_time:
        errors.append("Personal package firstInstallTime changed.")
    if before.version_name != after.version_name:
        errors.append("Personal package versionName changed.")
    if before.version_code != after.version_code:
        errors.append("Personal package versionCode changed.")
    if before.db_digest != after.db_digest:
        errors.append("Personal package SQLite database digest changed.")
    return errors


def _capture_prod_snapshot(device_id: str) -> PackageSnapshot:
    proc = subprocess.run(
        ["adb", "-s", device_id, "shell", "dumpsys", "package", PROD_PACKAGE],
        capture_output=True,
        text=True,
        check=False,
    )
    snap = parse_dumpsys_package(proc.stdout)
    if not snap.installed:
        return snap
    db_proc = subprocess.run(
        [
            "adb",
            "-s",
            device_id,
            "shell",
            f"run-as {PROD_PACKAGE} find files "
            r"\( -name '*.sqlite' -o -name '*.sqlite-wal' -o -name '*.sqlite-shm' -o -name '*.sqlite-journal' \) "
            "-exec sha256sum {} + | sort",
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    # Hash the output in memory so raw paths/checksums are never printed.
    digest = (
        hashlib.sha256(db_proc.stdout.encode("utf-8")).hexdigest()
        if db_proc.returncode == 0
        else None
    )
    return PackageSnapshot(
        installed=True,
        user_id=snap.user_id,
        first_install_time=snap.first_install_time,
        version_name=snap.version_name,
        version_code=snap.version_code,
        db_digest=digest,
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Run Android integration tests using the isolated "
            f"{INTEGRATION_PACKAGE} package without affecting {PROD_PACKAGE}."
        )
    )
    parser.add_argument("-d", "--device", required=True, help="ADB device ID.")
    parser.add_argument(
        "--target",
        default="integration_test/storage_test.dart",
        help="Integration test file under app/integration_test/.",
    )
    args = parser.parse_args(argv)

    verify_package_id_isolated(INTEGRATION_PACKAGE)
    cmd = build_flutter_test_command(args.device, args.target)

    before = _capture_prod_snapshot(args.device)
    print(
        f"Pre-check: {PROD_PACKAGE} installed={before.installed} "
        f"(integration flavor={INTEGRATION_FLAVOR}, package={INTEGRATION_PACKAGE})."
    )

    test_proc = subprocess.run(cmd, cwd=APP_DIR, check=False)

    after = _capture_prod_snapshot(args.device)
    errors = compare_snapshots(before, after)
    if errors:
        for err in errors:
            print(f"SAFETY VIOLATION: {err}", file=sys.stderr)
        return 2

    if before.installed:
        print(
            f"Post-check PASSED: {PROD_PACKAGE} preserved unchanged "
            f"(same userId, install time, version, and local DB state)."
        )
    else:
        print(
            f"Post-check PASSED: {PROD_PACKAGE} was not installed before or "
            "after the isolated integration run."
        )
    return test_proc.returncode


if __name__ == "__main__":
    raise SystemExit(main())
