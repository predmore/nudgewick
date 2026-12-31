"""Build a local unsigned APK v2 for Vellum. No install scripts."""
from pathlib import Path
import gzip, hashlib, io, os, re, tarfile

out = Path(os.environ.get('OUT', 'dist'))
v = Path('VERSION').read_text().strip()
assert re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', v)
base = 'home/root/xovi/exthome/appload/nudgewick'
files = {f'{base}/{f}': (out/'nudgewick'/f).read_bytes()
         for f in ('icon.png', 'manifest.json', 'resources.rcc')}
files[base+'/LICENSE'] = Path('LICENSE').read_bytes()

def archive(entries, control=False):
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode='w', format=tarfile.PAX_FORMAT) as tar:
        if not control:
            for parent in reversed(Path(base, 'LICENSE').parents):
                if str(parent) != base: continue
                d = tarfile.TarInfo(str(parent))
                d.type, d.mode = tarfile.DIRTYPE, 0o755
                tar.addfile(d)
        for name, data in entries.items():
            f = tarfile.TarInfo(name)
            f.size = len(data)
            if not control:
                f.pax_headers = {'APK-TOOLS.checksum.SHA1': hashlib.sha1(data).hexdigest()}
            tar.addfile(f, io.BytesIO(data))
        end = buf.tell()
    return gzip.compress(buf.getvalue()[:end if control else None], mtime=0)

data = archive(files)
info = f"""pkgname = nudgewick
pkgver = {v}-r0
pkgdesc = Sliding-block puzzles without end for reMarkable Paper Pro
url = https://github.com/predmore/nudgewick
arch = noarch
license = MIT
size = {sum(len(b) for b in files.values())}
depend = appload
depend = rmpp
datahash = {hashlib.sha256(data).hexdigest()}
"""
(out/f'nudgewick-{v}-r0.apk').write_bytes(archive({'.PKGINFO': info.encode()}, True) + data)
