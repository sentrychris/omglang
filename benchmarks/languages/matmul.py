import bench


def make(n, seed):
    rows = []
    for i in range(n):
        row = []
        for j in range(n):
            row.append(float((i * seed + j) % 10))
        rows.append(row)
    return rows


def multiply(a, b, n):
    out = []
    for i in range(n):
        ai = a[i]
        row = []
        for j in range(n):
            total = 0.0
            for k in range(n):
                total += ai[k] * b[k][j]
            row.append(total)
        out.append(row)
    return out


n = bench.size(250)
m = multiply(make(n, 3), make(n, 7), n)
t = 0.0
for i in range(n):
    t += m[i][i]
bench.finish(t)
