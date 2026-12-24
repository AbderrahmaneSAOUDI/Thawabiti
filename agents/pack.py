"""Recreate just the portable bundle. Keep the historical snapshot unchanged."""
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from install import ROOT, files

if __name__ == '__main__':
    with ZipFile(ROOT / 'portable.zip', 'w') as archive:
        for path in files():
            archive.writestr(ZipInfo(path.as_posix()), (ROOT / path).read_bytes(),
                             compress_type=ZIP_DEFLATED)
