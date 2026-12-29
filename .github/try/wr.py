import os, sys, time
c = lambda: time.monotonic_ns() // 1000
block = b"A" * 65536
t = c()
h = os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o666)
opened = c() - t
slowest = 0
for _ in range(2048):
    a = c()
    os.write(h, block)
    slowest = max(slowest, c() - a)
written = c() - t
os.close(h)
print(f"py   {written // 128} us/MiB, open {opened}, slowest write {slowest}, close {c() - t - written}")
os.remove(sys.argv[1])
