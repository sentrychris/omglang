import bench


def run(n):
    counts = {}
    x = 12345
    for i in range(n):
        x = (x * 1103515245 + 12345) & 0x7FFFFFFF
        key = "w" + str(x % 50021)
        if key in counts:
            counts[key] += 1
        else:
            counts[key] = 1
    most = 0
    for k, v in counts.items():
        if v > most:
            most = v
    before = len(counts)
    for i in range(2000):
        counts.pop("w" + str(i), None)
    return f"{before} {len(counts)} {most}"


bench.finish(run(bench.size(1500000)))
