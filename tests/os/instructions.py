# What the plugin instructions.c has counted, by proc and for each request; see there.
import bisect
import collections
import struct
import sys

kind, symbols, before, after, requests = sys.argv[1:6]
requests = float(requests)
most = int(sys.argv[6]) if len(sys.argv) > 6 else 60

if kind == "omg":
    # build_os.omg puts a table of all procs behind the kernel: where each begins, their names,
    # how many there are, how long the table is, and OMGNAMES.
    disk = open(symbols, "rb").read(4 << 20)
    end = 0
    while True:
        end = disk.index(b"OMGNAMES", end + 1)
        n, size = struct.unpack("<QQ", disk[end - 16:end])
        if 0 < n < 20000 and 4 * n < size < 1 << 20:
            break
    at = end + 8 - size
    low, high = 0x400000100000, 0x400000400000
    starts = [low + x for x in struct.unpack("<%dI" % n, disk[at:at + 4 * n])]
    names = [x.decode() for x in disk[at + 4 * n:end - 16].split(b"\0")]
else:
    rows = [line.split() for line in open(symbols)]
    rows = sorted((int(r[0], 16), r[2]) for r in rows if len(r) == 3 and r[1] in "tTwW")
    starts = [r[0] for r in rows]
    names = [r[1] for r in rows]
    low, high = 0xFFFFFFFF80000000, 1 << 64


def load(path):
    return {tuple(line.split()[:2]): int(line.split()[2]) for line in open(path)}


first, second = load(before), load(after)
instructions = collections.Counter()
calls = collections.Counter()
for block, runs in second.items():
    runs -= first.get(block, 0)
    if runs <= 0:
        continue
    address, n = int(block[0], 16), int(block[1]) * runs
    name = "(program)"
    if low <= address < high:
        i = bisect.bisect_right(starts, address) - 1
        name = names[i]
        if starts[i] == address:
            calls[name] += runs
    instructions[name] += n
program = instructions["(program)"]
everything = sum(instructions.values())
print("all %.0f, kernel %.0f, programs %.0f" % (everything / requests, (everything - program) / requests, program / requests))
for name, n in instructions.most_common(most):
    print("%9.1f %6.2f calls  %s" % (n / requests, calls[name] / requests, name))
