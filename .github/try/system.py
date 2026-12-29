# See system.omg: the same in Python.
import os, socket, subprocess, sys, time
top = sys.argv[1] if len(sys.argv) > 1 else "."
d = top + "/system-files-py"
def part(name, count, run):
    start = time.perf_counter_ns()
    run()
    print(f"{name}\t{(time.perf_counter_ns() - start) // count}")
os.mkdir(d)
FILES = 2000
names = [f"{d}/file{i}" for i in range(FILES)]
text = b"words " * 50
O = getattr(os, "O_BINARY", 0)
def write():
    for n in names:
        h = os.open(n, os.O_WRONLY | os.O_CREAT | os.O_TRUNC | O); os.write(h, text); os.close(h)
def read():
    for n in names:
        h = os.open(n, os.O_RDONLY | O)
        while os.read(h, 65536): pass
        os.close(h)
def each(f):
    def run():
        for n in names: f(n)
    return run
def times(n, f):
    def run():
        for _ in range(n): f()
    return run
part("write a small file", FILES, write)
part("read a small file", FILES, read)
part("ask about a file", FILES, each(os.stat))
part("list a folder, per name", FILES * 20, times(20, lambda: os.listdir(d)))
part("rename a file", FILES, each(lambda n: os.replace(n, n + "x")))
part("remove a file", FILES, each(lambda n: os.remove(n + "x")))
block = b"A" * 65536
def large():
    h = os.open(d + "/large", os.O_WRONLY | os.O_CREAT | O)
    for _ in range(2048): os.write(h, block)
    os.close(h)
def largeback():
    h = os.open(d + "/large", os.O_RDONLY | O)
    while os.read(h, 65536): pass
    os.close(h)
part("write 1 MiB", 128, large)
part("read 1 MiB", 128, largeback)
os.remove(d + "/large")
def lines():
    h = os.open(d + "/lines", os.O_WRONLY | os.O_CREAT | O)
    line = b"a line of some words, as programs write them\n"
    for _ in range(200000): os.write(h, line)
    os.close(h)
part("a line of output to a file", 200000, lines)
os.remove(d + "/lines")
if len(sys.argv) > 2: part("start a program and wait for it", 50, times(50, lambda: subprocess.call([sys.argv[2], top, "nothing"])))
l = socket.create_server(("127.0.0.1", 0)); port = l.getsockname()[1]
def connect():
    c = socket.create_connection(("127.0.0.1", port)); s, _ = l.accept(); c.close(); s.close()
part("connect, and close", 500, times(500, connect))
c = socket.create_connection(("127.0.0.1", port)); s, _ = l.accept()
for x in (c, s): x.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
def word():
    c.send(b"word"); s.recv(4); s.send(b"word"); c.recv(4)
part("a word there and back", 5000, times(5000, word))
part("read the clock", 1000000, times(1000000, time.perf_counter_ns))
part("sleep for 1 ms", 50, times(50, lambda: time.sleep(0.001)))
part("sleep for 16 ms", 30, times(30, lambda: time.sleep(0.016)))
os.rmdir(d)
