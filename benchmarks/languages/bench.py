# What the Python programs share: see ../lib/bench.omg.
import os
import re
import sys


def size(fallback):
    return int(sys.argv[1]) if len(sys.argv) > 1 else fallback


def finish(answer):
    print(answer)
    path = os.environ.get("OMG_BENCH_RSS")
    if not path or not os.path.exists("/proc/self/status"):
        return
    with open("/proc/self/status") as f:
        kib = re.search(r"VmHWM:\s*(\d+)", f.read())[1]
    with open(path, "w") as f:
        f.write(kib)
