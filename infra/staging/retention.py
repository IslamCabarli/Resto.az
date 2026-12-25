"""Report expired snapshots daily. Deletion requires separate off-site confirmation."""
from datetime import datetime, timedelta, timezone
import hashlib
from pathlib import Path
import re
import sys


FILES = ('database.dump', 'redis.rdb', 'SHA256SUMS', 'COMPLETE', 'OFFSITE_VERIFIED')


def expire(root, remove=False):
    if root.is_symlink() or not root.is_dir():
        raise ValueError('private backup directory required')
    cutoff = datetime.now(timezone.utc) - timedelta(days=14)
    expired = removed = 0
    for folder in root.iterdir():
        if not re.fullmatch(r'[0-9]{8}T[0-9]{6}Z-[A-Za-z0-9]{8}', folder.name):
            continue
        if folder.is_symlink() or not folder.is_dir():
            continue
        completed = folder / 'COMPLETE'
        if completed.is_symlink() or not completed.is_file() or completed.stat().st_mtime >= cutoff.timestamp():
            continue
        if datetime.strptime(folder.name[:16], '%Y%m%dT%H%M%SZ').replace(tzinfo=timezone.utc) >= cutoff:
            continue
        expired += 1
        if not remove or {f.name for f in folder.iterdir()} != set(FILES):
            continue
        if any(f.is_symlink() or not f.is_file() or f.stat().st_nlink != 1 for f in folder.iterdir()):
            continue
        manifest = (folder / 'SHA256SUMS').read_bytes()
        if (folder / 'OFFSITE_VERIFIED').read_bytes() != manifest:
            continue
        sums = []
        for name in FILES[:2]:
            with (folder / name).open('rb') as stream:
                digest = hashlib.file_digest(stream, 'sha256').hexdigest()
            sums.append(f'{digest}  {name}\n')
        # GNU coreutils writes two spaces on Linux, ' *' in binary mode on Git Bash.
        expected = ''.join(sums).encode()
        if manifest not in (expected, expected.replace(b'  ', b' *')):
            continue
        for name in reversed(FILES):
            (folder / name).unlink()
        folder.rmdir()
        removed += 1
    print(f'Older than 14 days: {expired}; verified removals: {removed}')


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != '--expire-verified'):
        sys.exit(2)
    expire(Path(sys.argv[1]), len(sys.argv) == 3)
