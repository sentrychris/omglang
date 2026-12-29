import bench


def make(depth):
    if depth == 0:
        return [None, None]
    return [make(depth - 1), make(depth - 1)]


def count(t):
    if t[0] is None:
        return 1
    return 1 + count(t[0]) + count(t[1])


def run(depth):
    keep = make(depth)
    total = 0
    for i in range(40):
        total += count(make(depth - 2))
    return total + count(keep)


bench.finish(run(bench.size(17)))
