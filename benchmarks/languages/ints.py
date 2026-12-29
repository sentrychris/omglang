import bench


def longest(n):
    best = 0
    best_at = 0
    for start in range(1, n):
        v = start
        steps = 0
        while v != 1:
            if v & 1 == 0:
                v = v >> 1
            else:
                v = v * 3 + 1
            steps += 1
        if steps > best:
            best = steps
            best_at = start
    return f"{best_at} {best}"


bench.finish(longest(bench.size(300000)))
