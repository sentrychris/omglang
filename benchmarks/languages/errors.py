import bench


def inner(i):
    if i % 3 == 0:
        raise RuntimeError("RuntimeError: no")
    return i


def middle(i):
    label = "turn " + str(i)
    return inner(i) + len(label)


def run(n):
    good = 0
    bad = 0
    for i in range(n):
        try:
            good += middle(i)
        except RuntimeError as err:
            bad += len(str(err))
    return f"{good} {bad}"


bench.finish(run(bench.size(400000)))
