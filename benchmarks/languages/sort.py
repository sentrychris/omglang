from functools import cmp_to_key

import bench


def run(n):
    xs = []
    x = 42
    for i in range(n):
        x = (x * 1103515245 + 12345) & 0x7FFFFFFF
        xs.append(x)
    ys = sorted(xs, key=cmp_to_key(lambda a, b: a - b))
    total = 0
    for i, v in enumerate(ys):
        if i > 0 and ys[i - 1] > v:
            return "not sorted"
        total = (total * 31 + v) & 0xFFFFFFFF
    return total


bench.finish(run(bench.size(300000)))
