#!/usr/bin/env python3
"""Render ignored local Firestore rules from the privately approved owner UID.

Never prints or logs the owner UID value and never deploys to Firebase.
"""

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / 'security/firestore_trsp_v1.rules.template'
UID_FILE = ROOT / '.agents/state/approved-owner-firebase-uid'
OUTPUT = ROOT / 'security/firestore.rules.local'


def render(template_text: str, owner_uid: str) -> str:
    cleaned = owner_uid.strip()
    if (
        not cleaned
        or any(ch.isspace() for ch in cleaned)
        or len(cleaned) > 128
        or any(ch in cleaned for ch in ('/', '\\', '"', "'"))
    ):
        raise ValueError('Invalid owner UID format')
    if '__APPROVED_OWNER_UID__' not in template_text:
        raise ValueError('Missing __APPROVED_OWNER_UID__ placeholder')
    return template_text.replace('__APPROVED_OWNER_UID__', json.dumps(cleaned))


def main() -> int:
    if not UID_FILE.is_file():
        print('Missing ignored owner UID file.', file=sys.stderr)
        return 1
    try:
        rendered = render(TEMPLATE.read_text(), UID_FILE.read_text())
    except ValueError as error:
        print(str(error), file=sys.stderr)
        return 1
    OUTPUT.write_text(rendered)
    print('Generated ignored security/firestore.rules.local (not deployed).')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
