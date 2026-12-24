"""Run one noninteractive check and return its status with a bounded byte tail."""
from pathlib import Path
import subprocess
import sys
import tempfile

LIMIT = 3200


def run(command):
    log = tempfile.NamedTemporaryFile(delete=False)
    path = Path(log.name)
    keep = False
    try:
        with log:
            status = subprocess.call(command, stdout=log, stderr=subprocess.STDOUT)
            size = log.tell()
            log.seek(max(0, size - LIMIT))
            tail = log.read()
        keep = bool(status and size > LIMIT)
        if size > LIMIT:
            print(f'[last {LIMIT} of {size} bytes]', flush=True)
        sys.stdout.buffer.write(tail)
        if keep:
            print(f'\n[failed, full log: {path}]')
        return status if status >= 0 else 128 - status
    finally:
        if not keep:
            path.unlink(missing_ok=True)


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit('Usage: brief.py COMMAND [ARGS...]')
    sys.exit(run(sys.argv[1:]))
