"""Preview or record a completed Thawabiti request. See .agents/rules/versioning.md."""

import argparse
from contextlib import closing
from datetime import date, datetime
from hashlib import sha256
import os
from pathlib import Path
import re
import shutil
import sqlite3
import sys
import tempfile
from zoneinfo import ZoneInfo


FIRST_DAY = date(2026, 11, 25)
NUMBER = rb"(?:0|[1-9][0-9]*)"
VERSION = rb"\.".join([NUMBER] * 3) + rb"\+" + NUMBER
KEY = re.compile(rb"""^(?:version|'version'|"version")[ \t]*:""", re.MULTILINE)
LINE = re.compile(rb"version:[ \t]+(" + VERSION + rb")(?:[ \t]+#[^\r\n]*)?[ \t]*\r?$", re.MULTILINE)


def read_version(path):
    return parse_version(path.read_bytes())


def parse_version(data):
    start = 3 if data.startswith(b"\xef\xbb\xbf") else 0
    keys = list(KEY.finditer(data[start:]))
    if len(keys) == 1:
        match = LINE.match(data, start + keys[0].start())
        if match:
            return data, match.span(1), match[1].decode("ascii")
    raise ValueError("Expected exactly one top-level version: MAJOR.MINOR.PATCH+BUILD")


def next_version(current, instant):
    berlin = ZoneInfo("Europe/Berlin")
    today = datetime.now(berlin) if instant is None else instant.astimezone(berlin)
    days = (today.date() - FIRST_DAY).days
    if days < 0:
        raise ValueError("Berlin date precedes the first commit")
    name, build = current.split("+")
    major, _, patch = name.split(".")
    return f"{major}.{days}.{int(patch) + 1}+{build}"


def finish_pending(db, path):
    pending = db.execute("SELECT id, previous, target FROM receipts WHERE previous IS NOT NULL").fetchone()
    if pending is None:
        return
    request, previous, target = pending
    data, (start, end), current = read_version(path)
    if current == previous:
        output = tempfile.NamedTemporaryFile(dir=path.parent, delete=False)
        temp = Path(output.name)
        try:
            with output:
                output.write(data[:start] + target.encode("ascii") + data[end:])
                output.flush()
                os.fsync(output.fileno())
            shutil.copymode(path, temp)
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)
    elif current != target:
        raise ValueError("Manifest conflicts with a pending completion receipt")
    db.execute("UPDATE receipts SET previous = NULL WHERE id = ?", (request,))


def prompt_version(root, request_id, *, complete=False, expect=None, instant=None):
    if not request_id.strip():
        raise ValueError("A stable submission ID is required")
    request = sha256(request_id.encode("utf-8")).hexdigest()
    path = root / "app/pubspec.yaml"
    _, _, current = read_version(path)
    ledger = root / ".agents/state/prompt_versions.sqlite3"
    if not complete and not ledger.exists():
        return next_version(current, instant)

    ledger.parent.mkdir(parents=True, exist_ok=True)
    with closing(sqlite3.connect(ledger, timeout=30)) as db:
        with db:
            db.execute("BEGIN IMMEDIATE")
            db.execute("CREATE TABLE IF NOT EXISTS receipts (id TEXT PRIMARY KEY, previous TEXT, target TEXT NOT NULL)")
            if complete:
                finish_pending(db, path)
            _, _, current = read_version(path)
            receipt = db.execute("SELECT target FROM receipts WHERE id = ?", (request,)).fetchone()
            if receipt:
                target = receipt[0]
            else:
                # A preview during crash recovery sees the already-reserved version.
                pending = db.execute("SELECT target FROM receipts WHERE previous IS NOT NULL").fetchone()
                target = next_version(pending[0] if pending else current, instant)
            if expect is not None and target != expect:
                raise ValueError(f"Stale preview: expected {expect}, calculated {target}")
            if expect is not None and receipt and current != target:
                raise ValueError("This release was already counted and the manifest has since changed")
            if not complete or receipt:
                return target
            # Commit the intent before replacing the manifest. Any later caller
            # can finish it whether the process stopped before or after replace.
            db.execute("INSERT INTO receipts VALUES (?, ?, ?)", (request, current, target))
        with db:
            db.execute("BEGIN IMMEDIATE")
            finish_pending(db, path)
        return target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("preview", "complete"))
    parser.add_argument("request_id")
    parser.add_argument("--expect", metavar="VERSION")
    args = parser.parse_args()
    try:
        print(prompt_version(Path(__file__).resolve().parents[1], args.request_id,
                             complete=args.action == "complete", expect=args.expect))
    except (OSError, ValueError, KeyError, sqlite3.Error) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
