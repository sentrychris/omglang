# Run in gdb by tests/gdb.sh: goes through a program an instruction at a
# time from its first call of `add` on, and says whether gdb finds the way
# back to its start from each of them. Those of a library (WriteFile on Windows)
# are gone through as well, but what gdb finds there says nothing about us.
import gdb

STEPS = 3000
gdb.execute("set pagination off")
gdb.execute("break 'add'")
gdb.execute("run", to_string=True)
wrong = []
others = 0
procs = set()
for _ in range(STEPS):
    gdb.execute("stepi", to_string=True)
    frame = gdb.newest_frame()
    names = []
    while frame:
        names.append(frame.name() or "?")
        frame = frame.older()
    procs.add(names[0])
    if gdb.solib_name(gdb.newest_frame().pc()):
        others += 1
    elif names[-2:] != ["<top-level>", "_start"] or "?" in names:
        wrong.append((hex(gdb.newest_frame().pc()), names))
print("%d instructions in %s procs, %d wrong" % (STEPS, "many" if len(procs) > 9 else len(procs), len(wrong)))
for place, names in wrong[:5]:
    print(place, " < ".join(names))
if others:
    print("%d of them in libraries" % others)
