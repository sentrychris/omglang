# Makes small HFS+ disks that somebody could make to do harm.
#
#   python3 -I tests/foreign/harm_hfs.py KIND OUT [N]
#
#   loop       an attribute whose second list of pieces is too short for it                   harm-loop
#   fan        a tree of N levels where 200 entries of each node lead to the same one below   harm-hfs-tree: 10
#   memory     N files, each of 16 MiB that is packed as a whole in an attribute
#
# As in harm_apfs.py.
import struct, sys, zlib
BS = 4096
NODE = 4096
kind, outp = sys.argv[1], sys.argv[2]
disk = {}
def u16(s): return s.encode('utf-16-be')
def name(s): return struct.pack('>H', len(s)) + u16(s)
def fork(size, extents, blocks=None):
    e = b''.join(struct.pack('>II', a, n) for a, n in extents).ljust(64, b'\0')
    return struct.pack('>QII', size, 0, sum(n for a, n in extents) if blocks is None else blocks) + e
def node(k, height, recs, flink=0):
    b = bytearray(NODE)
    struct.pack_into('>IIbBHH', b, 0, flink, 0, k, height, len(recs), 0)
    at = 14
    for i, r in enumerate(recs):
        struct.pack_into('>H', b, NODE - 2 - 2 * i, at)
        b[at:at + len(r)] = r
        at += len(r)
    struct.pack_into('>H', b, NODE - 2 - 2 * len(recs), at)
    assert at <= NODE - 2 * (len(recs) + 1), at
    return bytes(b)
def header(depth, root, nodes, longest, order=0xCF):
    h = struct.pack('>HIIIIHHIIHIBBI', depth, root, 0, 0, 0, NODE, longest, nodes, 0, 0, 0, 0, order, 6).ljust(106, b'\0')
    b = bytearray(NODE)
    struct.pack_into('>IIbBHH', b, 0, 0, 0, 1, 0, 3, 0)
    b[14:14 + 106] = h
    for i, o in enumerate([14, 120, 248, NODE - 8]): struct.pack_into('>H', b, NODE - 2 - 2 * i, o)
    return bytes(b)
def rec(key, val):
    r = struct.pack('>H', len(key)) + key
    if len(r) % 2: r += b'\0'
    return r + val
def ckey(parent, s): return struct.pack('>I', parent) + name(s)
def akey(nr, start, s): return struct.pack('>HII', 0, nr, start) + name(s)
def perms(mode, flags=0, special=1): return struct.pack('>IIBBHI', 0, 0, 0, flags, mode, special)
def folder(nr): return (struct.pack('>HHII', 1, 0, 0, nr) + b'\0' * 20 + perms(0o40755)).ljust(88, b'\0')
def file(nr, data, flags=0, mode=0o100644): return (struct.pack('>HHII', 2, 0, 0, nr) + b'\0' * 20 + perms(mode, flags)).ljust(88, b'\0') + data + fork(0, [])
def thread(k, parent, s): return struct.pack('>HHI', k, 0, parent) + name(s)

cat, att = [], []            # nodes behind the header node
base = [rec(ckey(1, 'BAD'), folder(2)), rec(ckey(2, ''), thread(3, 1, 'BAD'))]
data = []                    # blocks of contents
DATA = 200
files = []
if kind == 'loop':
    # the attribute has four blocks; the record for blocks from 1 on has only one
    data = [b'fpmc' + struct.pack('<IQ', 3, 100) + b'\0' * 4080]
    files = [('a', 16, 0x20)]
    att = [node(-1, 1, [
        rec(akey(16, 0, 'com.apple.decmpfs'), struct.pack('>II', 0x20, 0) + fork(4 * BS, [(DATA, 1)])),
        rec(akey(16, 1, 'com.apple.decmpfs'), struct.pack('>II', 0x30, 0) + struct.pack('>II', DATA, 1).ljust(64, b'\0'))])]
if kind == 'memory':
    z = zlib.compress(b'\0' * (16 << 20), 9)
    whole = b'fpmc' + struct.pack('<IQ', 3, 16 << 20) + z
    n = -(-len(whole) // BS)
    whole = whole.ljust(n * BS, b'\0')
    data = [whole[i * BS:(i + 1) * BS] for i in range(n)]
    files = [(f'f{i:03}', 100 + i, 0x20) for i in range(int(sys.argv[3]))]
    rs = [rec(akey(nr, 0, 'com.apple.decmpfs'), struct.pack('>II', 0x20, 0) + fork(n * BS, [(DATA, n)])) for _, nr, _ in files]
    leaves = [rs[i:i + 25] for i in range(0, len(rs), 25)]
    att = [node(-1, 1, l, i + 3 if i + 1 < len(leaves) else 0) for i, l in enumerate(leaves)]
    att = [node(0, 2, [rec(l[0][2:2 + struct.unpack('>H', l[0][:2])[0]], struct.pack('>I', i + 2)) for i, l in enumerate(leaves)])] + att
recs = base + [rec(ckey(2, n), file(nr, fork(0, []), fl)) for n, nr, fl in files] + [rec(ckey(nr, ''), thread(4, 2, n)) for n, nr, fl in files]
def key_of(r): return r[2:2 + struct.unpack('>H', r[:2])[0]]
def leaves_of(recs):
    out, cur, size = [], [], 14 + 2
    for r in recs:
        if size + len(r) + 2 > NODE: out.append(cur); cur, size = [], 16
        cur.append(r); size += len(r) + 2
    return out + [cur]
ls = leaves_of(recs)
depth = 1
if kind == 'fan':
    # A tree of DEPTH levels where each node leads 200 times to the same one below, and the last has nothing in it.
    depth = int(sys.argv[3])
    assert len(ls) == 1
    # nodes 1..: good chain: node i (level depth-i+1) for i = 1..depth ; bad ones follow
    good = lambda lv: depth - lv + 1
    bad = lambda lv: depth + (depth - lv)
    cat = [None] * (2 * depth)
    for lv in range(depth, 0, -1):
        if lv == 1:
            cat[good(1)] = node(-1, 1, ls[0]); cat[bad(1)] = node(-1, 1, [])
        else:
            far = [rec(ckey(2, '\uf000'), struct.pack('>I', bad(lv - 1)))] * 200
            cat[good(lv)] = node(0, lv, [rec(ckey(1, ''), struct.pack('>I', good(lv - 1)))] + (far if lv == depth else []))
            if lv < depth: cat[bad(lv)] = node(0, lv, far)
    cat = cat[1:]
elif len(ls) == 1: cat = [node(-1, 1, ls[0])]
else:
    depth = 2
    cat = [node(0, 2, [rec(key_of(l[0]), struct.pack('>I', i + 2)) for i, l in enumerate(ls)])] + [node(-1, 1, l, i + 3 if i + 1 < len(ls) else 0) for i, l in enumerate(ls)]
cat = [header(depth, 1, len(cat) + 1, 516)] + cat
att = [header(2 if len(att) > 1 else (1 if att else 0), 1 if att else 0, len(att) + 1, 264)] + att
CAT, ATT = 10, 110
assert len(cat) < 100 and len(att) < 90
total = DATA + len(data) + 10
img = bytearray(total * BS)
for i, b in enumerate(cat): img[(CAT + i) * BS:(CAT + i + 1) * BS] = b
for i, b in enumerate(att): img[(ATT + i) * BS:(ATT + i + 1) * BS] = b
for i, b in enumerate(data): img[(DATA + i) * BS:(DATA + i + 1) * BS] = b
v = struct.pack('>2sH15IIQ'.replace('15II','16I'), b'H+', 4, 1 << 8, 0, 0, 0, 0, 0, 0, len(files), 0, BS, total, 10, 0, 0, 0, 1000, 0)
v = v[:80].ljust(112, b'\0')
v += fork(BS, [(5, 1)]) + fork(0, []) + fork(len(cat) * NODE, [(CAT, len(cat))]) + fork(len(att) * NODE, [(ATT, len(att))]) + fork(0, [])
img[1024:1024 + len(v)] = v
open(outp, 'wb').write(img)
