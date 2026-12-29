# What system.omg does, in Python: see there.
import os, socket, subprocess, sys, time

top = sys.argv[1] if len(sys.argv) > 1 else "."


def part(name, count, run, times=1):
    start = time.perf_counter_ns()
    for _ in range(times):
        run()
    print(f"{name}\t{(time.perf_counter_ns() - start) // count}")


# --- files -------------------------------------------------------------

folder = top + "/system-files-py"
os.mkdir(folder)
names = [f"{folder}/file{i}" for i in range(2000)]
text = b" ".join([b"words"] * 60)
BINARY = getattr(os, "O_BINARY", 0)
WRITE = os.O_WRONLY | os.O_CREAT | os.O_TRUNC | BINARY


def each(name, run):
    def all_of_them():
        for n in names:
            run(n)

    part(name, len(names), all_of_them)


def write(n):
    h = os.open(n, WRITE)
    os.write(h, text)
    os.close(h)


def read(n):
    h = os.open(n, os.O_RDONLY | BINARY)
    while os.read(h, 65536):
        pass
    os.close(h)


each("write a small file", write)
each("read a small file", read)
each("ask about a file", os.stat)
part("list a folder, per name", 20 * len(names), lambda: os.listdir(folder), 20)
each("rename a file", lambda n: os.replace(n, n + "x"))
each("remove a file", lambda n: os.remove(n + "x"))

block = b"A" * 65536
large = folder + "/large"


def write_large():
    h = os.open(large, WRITE)
    for _ in range(2048):
        os.write(h, block)
    os.close(h)


part("write 1 MiB", 128, write_large)
part("read 1 MiB", 128, lambda: read(large))
os.remove(large)


def write_lines():
    h = os.open(large, WRITE)
    for _ in range(200000):
        os.write(h, b"a line of some words, as programs write them\n")
    os.close(h)


part("a line of output to a file", 200000, write_lines)
os.remove(large)
os.rmdir(folder)

# --- programs ----------------------------------------------------------

if len(sys.argv) > 2:
    program = [sys.argv[2], top, "nothing"]
    part("start a program and wait for it", 50, lambda: subprocess.call(program), 50)

# --- connections -------------------------------------------------------

listener = socket.create_server(("127.0.0.1", 0))
port = listener.getsockname()[1]


def connect():
    ours = socket.create_connection(("127.0.0.1", port))
    theirs, _ = listener.accept()
    ours.close()
    theirs.close()


part("connect, and close", 500, connect, 500)
ours = socket.create_connection(("127.0.0.1", port))
theirs, _ = listener.accept()
for s in (ours, theirs):
    s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)


def word():
    ours.send(b"word")
    theirs.recv(4)
    theirs.send(b"word")
    ours.recv(4)


part("a word there and back", 5000, word, 5000)

# --- time --------------------------------------------------------------

part("read the clock", 1000000, time.perf_counter_ns, 1000000)
part("sleep for 1 ms", 50, lambda: time.sleep(0.001), 50)
part("sleep for 16 ms", 30, lambda: time.sleep(0.016), 30)
listener.settimeout(0.001)


def wait():
    try:
        listener.accept()
    except TimeoutError:
        pass


part("wait 1 ms for a connection", 50, wait, 50)
