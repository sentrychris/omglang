# primes.py COPIES: how many primes there are in 200 pieces of the numbers to 2,000,000.
import multiprocessing
import sys


def primes_in(piece):
    found = 0
    for n in range(piece * 10000, (piece + 1) * 10000):
        if n < 2:
            continue
        d = 2
        while d * d <= n and n % d != 0:
            d += 1
        if d * d > n:
            found += 1
    return found


if __name__ == "__main__":
    with multiprocessing.Pool(int(sys.argv[1])) as pool:
        print(sum(pool.map(primes_in, range(200), chunksize=1)))
