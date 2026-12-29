# Makes small APFS disks that somebody could make to do harm, with sums that are right.
#
#   python3 -I tests/foreign/harm_apfs.py KIND OUT [N [SIZE-OF-A-BLOCK]]
#
#   fan        a tree of N levels where 100 entries of each node lead to the same one below   harm-apfs-tree: 5
#   fansnap    the same in the tree of older states, which is read while mounting             harm-states: 8
#   attr       N files, each with an attribute of 16 MiB that is nowhere on the disk          harm-attributes: 100 16384
#   names      the name of a volume has orders for a terminal in it                           harm-names
#   slash      the name of an older state has a "/" in it                                     harm-slash
#   ring       N first blocks with a wrong sum                                                harm-ring: 3000
#   ckpt       N lists that name the same 16 MiB again and again                              harm-written: 40
#
# The disks are in tests/foreign/disks, and what has to come of them is in tests/foreign.sh.
import struct, sys
BS = int(sys.argv[4]) if len(sys.argv) > 4 else 4096
kind, outp = sys.argv[1], sys.argv[2]
N = int(sys.argv[3]) if len(sys.argv) > 3 else 0
XID = 5
def summed(b):
    b = bytearray(b); m = 0xFFFFFFFF
    lo = hi = 0
    for (w,) in struct.iter_unpack('<I', bytes(b[8:])):
        lo += w; hi += lo
    lo %= m; hi %= m
    f = m - (lo + hi) % m
    struct.pack_into('<II', b, 0, f, m - (lo + f) % m)
    return bytes(b)
def block(oid, typ, sub, body, xid=XID, size=None):
    return summed((struct.pack('<QQQII', 0, oid, xid, typ, sub) + body).ljust(size or BS, b'\0'))
def tree(oid, sub, level, recs, root=False, fixed=None):
    fl = (1 if root else 0) | (2 if level == 0 else 0) | (4 if fixed else 0)
    b = bytearray(BS)
    w = 4 if fixed else 8
    table = len(recs) * w
    keys = 56 + table
    end = BS - (40 if root else 0)
    k = v = 0
    for i, (key, val) in enumerate(recs):
        v += len(val)
        if fixed: struct.pack_into('<HH', b, 56 + i * w, k, v)
        else: struct.pack_into('<HHHH', b, 56 + i * w, k, len(key), v, len(val))
        b[keys + k:keys + k + len(key)] = key; k += len(key)
        b[end - v:end - v + len(val)] = val
    assert keys + k <= end - v, (keys, k, end, v)
    struct.pack_into('<HHIHH', b, 32, fl, level, len(recs), 0, table)
    return block(oid, 2 if root else 3, sub, bytes(b[32:]))
blocks = {}
q = struct.pack
key = lambda nr, k: q('<Q', nr | k << 60)
# 0 copy; 10 .. ring; 100 omap 101 its tree; 110 apsb; 120 volume omap, 121 tree; 130.. files; 160 snapshots; 200.. data
ring, many = 10, 8
VOLS = [b'BAD\0'] if kind != 'names' else [b'GOOD\0', b'X\x1b]0;owned\x07\x1b[31mRED\nomg-mount: all is well\0']
total = 600
def files_tree():
    r = []
    if kind == 'attr':
        for i in range(N): r.append((i + 100, 3, b'', q('<QQ', 2, i + 100) + b'\0' * 40 + q('<IIIIIIHHQ', 1, 0, 0, 0x20, 0, 0, 0o100644, 0, 0)))
        for i in range(N): r.append((i + 100, 4, q('<H', 18) + b'com.apple.decmpfs\0', q('<HHQQQQQ', 1, 48, 50, (16 << 20) - BS, BS, 0, 0) + b'\0' * 8))
        r.append((50, 8, q('<Q', 0), q('<QQQ', BS, 200, 0)))
        r.append((50, 8, q('<Q', BS), q('<QQQ', (32 << 20), 0, 0)))
        blocks[200] = (b'fpmc' + q('<IQ', 3, 100)).ljust(BS, b'\0')
    if kind == 'names':
        r.append((100, 3, b'', q('<QQ', 2, 100) + b'\0' * 40 + q('<IIIIIIHHQ', 1, 0, 0, 0, 0, 0, 0o100644, 0, 0)))
        r.append((2, 9, q('<H', 2) + b'a\0', q('<QQH', 100, 0, 8)))
    if kind == 'attr':
        for i in range(N): r.append((2, 9, q('<H', 5) + b'f%03d\0' % i, q('<QQH', i + 100, 0, 8)))
    r.append((2, 3, b'', q('<QQ', 1, 2) + b'\0' * 40 + q('<IIIIIIHHQ', 2, 0, 0, 0, 0, 0, 0o40755, 0, 0)))
    r.sort(key=lambda e: (e[0], e[1], e[2]))
    return [(key(n, k) + kk, v) for n, k, kk, v in r]
recs = files_tree()
if kind == 'fan':
    # levels N-1 .. 0; the good way is the first child, 100 others go to the same bad one
    good = lambda lv: 130 + (N - 1 - lv); bad = lambda lv: 145 + (N - 1 - lv)
    for lv in range(N - 1, -1, -1):
        top = lv == N - 1
        if lv == 0:
            blocks[good(0)] = tree(good(0), 14, 0, recs); blocks[bad(0)] = tree(bad(0), 14, 0, [])
        else:
            far = [(key(2, 9) + b'\x02\0zz', q('<Q', bad(lv - 1)))] * 100
            blocks[good(lv)] = tree(good(lv), 14, lv, [(key(1, 0), q('<Q', good(lv - 1)))] + (far if top else []), root=top)
            if not top: blocks[bad(lv)] = tree(bad(lv), 14, lv, far)
else: blocks[130] = tree(130, 14, 0, recs, root=True)
snap = 0
if kind == 'fansnap':
    # the same in the tree of older states, which is looked at when the disk is mounted
    snap = 160
    for lv in range(N - 1, -1, -1):
        me = 160 + (N - 1 - lv)
        blocks[me] = tree(me, 16, lv, [(key(5, 11) + b'\0\0', q('<Q', me + 1))] * (100 if lv else 10), root=lv == N - 1)
if kind == 'slash':
    snap = 160
    nm = b'com.apple.TimeMachine./etc/shadow/aaaaa.backup\0'
    blocks[160] = tree(160, 16, 0, [(key(4, 1), q('<QQQQQIIH', 130, 110, 10**18, 10**18, 0, 0, 0, len(nm)) + nm)], root=True)
vols = []
for i, nm in enumerate(VOLS):
    sb = bytearray(BS)
    struct.pack_into('<I', sb, 32, 0x42535041)
    struct.pack_into('<Q', sb, 56, 0x4000 if (kind == 'names' and i == 1) else 0)
    struct.pack_into('<I', sb, 116, 0x40000000)
    struct.pack_into('<QQQ', sb, 128, 120, 130, 0)
    struct.pack_into('<Q', sb, 152, snap)
    sb[240:256] = bytes([i + 1]) * 16
    struct.pack_into('<Q', sb, 264, 1)
    sb[704:704 + len(nm)] = nm
    blocks[110 + i] = block(1026 + i, 13, 0, bytes(sb[32:]))
    vols.append(1026 + i)
def omap(at, recs):
    blocks[at] = block(at, 0x4000000B, 0, q('<IIIIQQ', 0, 0, 0x40000002, 0x40000002, at + 1, 0))
    blocks[at + 1] = tree(at + 1, 11, 0, recs, root=True, fixed=True)
omap(100, [(q('<QQ', v, XID), q('<IIQ', 0, BS, 110 + i)) for i, v in enumerate(vols)])
omap(120, [])
big = None
if kind == 'ring': many = N; ring = total; total += N
if kind == 'ckpt':
    # one block of 16 MiB with a right sum, which is named again and again
    total = 600 + (16 << 20) // BS; many = N
    big = summed(q('<QQQII', 0, 77, XID, 5, 0).ljust(16 << 20, b'\1'))
sb = bytearray(BS)
struct.pack_into('<IIQ', sb, 32, 0x4253584E, BS, total)
struct.pack_into('<QQQ', sb, 48, 0, 0, 2)
struct.pack_into('<IIQQ', sb, 104, many, 0, ring, 0)
struct.pack_into('<IIII', sb, 128, 0, 0, 0, 2 if kind != 'ckpt' else N)
struct.pack_into('<QQ', sb, 152, 77, 100)
for i, v in enumerate(vols): struct.pack_into('<Q', sb, 184 + i * 8, v)
nx = block(1, 0x80000001, 0, bytes(sb[32:]))
with open(outp, 'wb') as f:
    f.truncate(total * BS)
    def put(nr, b): f.seek(nr * BS); f.write(b)
    put(0, nx)
    if kind == 'ckpt':
        per = (BS - 40) // 40
        e = b''.join(q('<IIIIQQQ', 5, 0, 16 << 20, 0, 0, 77, 600) for _ in range(per))
        cp = block(9, 0x4000000C, 0, q('<II', 1, per) + e)
        for i in range(1, many): put(ring + i, cp)
        put(ring, nx); put(600, big)
    elif kind == 'ring':
        bad = bytearray(nx); bad[3000] ^= 1
        for i in range(many): put(ring + i, bad)
    else:
        put(ring, block(9, 0x4000000C, 0, q('<II', 1, 0))); put(ring + 1, nx)
    for nr, b in blocks.items(): put(nr, b)
