import bench


def sieve(n):
    composite = bytearray(n + 1)
    count = 0
    i = 2
    while i <= n:
        if composite[i] == 0:
            count += 1
            j = i * i
            while j <= n:
                composite[j] = 1
                j += i
        i += 1
    return count


bench.finish(sieve(bench.size(20000000)))
