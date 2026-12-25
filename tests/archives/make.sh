#!/bin/bash
# Makes the archives in tests/archives/given with other people's
# programs: GNU tar, Python's zipfile, Info-ZIP. Needed only when one is
# to be added; the files are in the repository. Run it from there.
#
#     bash tests/archives/make.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
to="$here/given"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
umask 022
mkdir -p in/dir
printf 'alpha\n' > in/a.txt
: > in/empty
printf 'umlaut\n' > "in/ü.txt"
python3 -c 'open("in/dir/b.bin", "wb").write(bytes(i * 7 % 256 for i in range(1000)))'
long=$(printf 'n%.0s' $(seq 120))
printf 'long\n' > "in/dir/$long.txt"
ln -s a.txt in/link
ln in/a.txt in/hard
printf '#!/bin/sh\n' > in/run
chmod 755 in/run
chmod 600 in/dir/b.bin
find in -exec touch -h -d '2025-12-25 02:33:20.25 UTC' {} +
t() { TZ=UTC tar --sort=name --owner=ada:1000 --group=users:100 "$@"; }
t --format=gnu -czf "$to/gnu.tar.gz" in
t --format=gnu -cJf "$to/gnu.tar.xz" in
t --format=gnu -cjf "$to/gnu.tar.bz2" in
t --format=gnu --zstd -cf "$to/gnu.tar.zst" in
t --format=posix --pax-option=delete=atime,delete=ctime -czf "$to/pax.tar.gz" in
t --format=ustar --exclude='nnn*' -cf - in | gzip -9n > "$to/ustar.tar.gz"
t --format=v7 --exclude='nnn*' -cf - in | gzip -9n > "$to/v7.tar.gz"
# one file of 1 MB with three bytes in it, and one behind it
mkdir holes
python3 - <<'P'
h = open("holes/sparse", "wb")
h.seek(500000); h.write(b"abc"); h.truncate(1000000)
P
printf 'after\n' > holes/z
touch -d '2025-12-25 02:33:20 UTC' holes/* holes
t -S --format=gnu -czf "$to/holes-gnu.tar.gz" holes
t -S --format=posix --pax-option=delete=atime,delete=ctime -czf "$to/holes-pax.tar.gz" holes
mkfifo pipe
t -cf - pipe in/a.txt | gzip -9n > "$to/pipe.tar.gz"
(cd in && TZ=UTC zip -qryX "$to/infozip.zip" . -x '*nnn*')
# two gzip files one after the other are one
(printf 'one ' | gzip -9n; printf 'two\n' | gzip -9n) > "$to/two.txt.gz"
(printf 'one ' | xz; printf 'two\n' | xz) > "$to/two.txt.xz"
printf '\037\235\220' > "$to/other.tar.Z"
python3 - "$to" <<'P'
import sys, zipfile, io
to = sys.argv[1]
when = (2025, 12, 25, 2, 33, 20)

class Out(io.RawIOBase):                    # nobody can seek in it
    def __init__(self, path): self.h = open(path, "wb")
    def writable(self): return True
    def write(self, b): return self.h.write(bytes(b))

def info(name, system=3, mode=0o100644):
    z = zipfile.ZipInfo(name, when)
    z.create_system = system
    z.external_attr = mode << 16 if system == 3 else 0
    z.compress_type = zipfile.ZIP_DEFLATED
    return z

# sizes and sums come after the files
with zipfile.ZipFile(Out(to + "/stream.zip"), "w") as z:
    with z.open(info("a.txt"), "w") as h: h.write(b"alpha\n")
    with z.open(info("ü.txt"), "w") as h: h.write(b"umlaut\n")
# sizes of 64 bits
with zipfile.ZipFile(to + "/zip64.zip", "w") as z:
    with z.open(info("a.txt"), "w", force_zip64=True) as h: h.write(b"alpha\n")
    with z.open(info("b.txt"), "w", force_zip64=True) as h: h.write(b"beta\n")
# as DOS had them: names in code page 437, and the other slash
with zipfile.ZipFile(to + "/dos.zip", "w") as z:
    z.writestr(info("DIR/B.TXT", 0), b"beta\r\n")
    z.writestr(info("XBER.TXT", 0), b"over\r\n")
b = open(to + "/dos.zip", "rb").read()
b = b.replace(b"XBER.TXT", b"\x9aBER.TXT").replace(b"DIR/B.TXT", b"DIR\\B.TXT")
open(to + "/dos.zip", "wb").write(b)
# something in front of it and a remark behind
with zipfile.ZipFile(io.BytesIO(), "w") as z: pass
m = io.BytesIO()
with zipfile.ZipFile(m, "w") as z:
    z.writestr(info("a.txt"), b"alpha\n")
    z.comment = b"PK\x05\x06 is no end"
open(to + "/framed.zip", "wb").write(b"#!/bin/sh\nexit\n" + m.getvalue())
P
