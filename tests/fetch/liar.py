"""A server that says whatever it is told to, for tests/fetch.sh.

    python3 liar.py PORT

What it answers stands in the request, so the test is where the lie is:

    /say?step=N&end=E    the bytes in the header X-Answer (base64), N at a time. Then it ends the
                         connection; with end=keep it reads the next request, and with end=hang
                         it does nothing more
    /who                 "C R": the how manieth connection this is, and request on it. With
                         ?then=close it ends the connection afterwards without a word, with
                         ?then=drop when the next request has come, and ?keep=N promises to
                         wait N seconds
    /early               413 before the body has come, which it does not read
    /silent              nothing at all; /drip a byte every 50 ms; /half half of it, then nothing
    /for-ever/WHAT       heads, interim, line, chunks, marks, zeros, bomb or trailers without end
"""

import base64, itertools, socket, sys, threading, time, zlib
from urllib.parse import parse_qs, urlsplit

count = itertools.count(1)


def request(f):
    line = f.readline().decode("latin-1").split()
    if len(line) != 3:
        return None
    headers = {}
    while True:
        h = f.readline().decode("latin-1").rstrip("\r\n")
        if not h:
            break
        name, _, value = h.partition(":")
        headers[name.lower()] = value.strip()
    return line[0], line[1], headers


def body(f, headers):
    if "chunked" in headers.get("transfer-encoding", ""):
        while True:
            n = int(f.readline(), 16)
            f.read(n + 2)
            if n == 0:
                return
    f.read(int(headers.get("content-length", 0)))


def answer(text, more=""):
    return f"HTTP/1.1 200 OK\r\nContent-Length: {len(text)}\r\n{more}\r\n{text}".encode()


def for_ever(c, what):
    start = b"HTTP/1.1 200 OK\r\n"
    chunked = start + b"Transfer-Encoding: chunked\r\n\r\n"
    first, then = {
        "heads": (start, b"A: b\r\n" * 1000),
        "interim": (b"", b"HTTP/1.1 100 Continue\r\n\r\n" * 100),
        "line": (start + b"A: ", b"b" * 10000),
        "chunks": (chunked, b"1\r\na\r\n" * 1000),
        "marks": (chunked, (b"1;" + b"x" * 1000 + b"\r\na\r\n") * 10),
        "zeros": (start + b"\r\n", bytes(65536)),
        "trailers": (chunked + b"0\r\n", b"A: b\r\n" * 1000),
        "bomb": (start + b"Content-Encoding: deflate\r\n\r\n", b""),
    }[what]
    c.sendall(first)
    pack = zlib.compressobj()
    try:
        while True:
            c.sendall(pack.compress(bytes(10_000_000)) if what == "bomb" else then)
    except OSError:
        pass


def serve(c):
    me = next(count)
    f = c.makefile("rb")
    c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    drop = False
    for n in itertools.count(1):
        r = request(f)
        if r is None:
            return
        method, address, headers = r
        parts = urlsplit(address)
        path, query = parts.path, {k: v[0] for k, v in parse_qs(parts.query).items()}
        if path == "/early":
            c.sendall(b"HTTP/1.1 413 Too much\r\nContent-Length: 2\r\n\r\nno")
            time.sleep(1)
            return
        body(f, headers)
        if drop:
            return
        if path == "/say":
            b = base64.b64decode(headers["x-answer"])
            step = int(query.get("step", 1000000))
            for at in range(0, len(b), step):
                c.sendall(b[at:at + step])
            if query.get("end") == "hang":
                time.sleep(20)
            if query.get("end") != "keep":
                return
        elif path == "/who":
            then = query.get("then")
            b = answer(f"{me} {n}", f"Keep-Alive: timeout={query['keep']}\r\n" if "keep" in query else "")
            c.sendall(b[:b.index(b"\r\n\r\n") + 4] if method == "HEAD" else b)
            if then == "close":
                return
            drop = then == "drop"
        elif path == "/silent":
            time.sleep(20)
        elif path == "/drip":
            c.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 400\r\n\r\n")
            for _ in range(400):
                c.sendall(b".")
                time.sleep(0.05)
        elif path == "/half":
            c.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\n.....")
            time.sleep(20)
        elif path.startswith("/for-ever/"):
            return for_ever(c, path[10:])
        else:
            c.sendall(b"HTTP/1.1 404 No\r\nContent-Length: 0\r\n\r\n")


def run(c):
    try:
        serve(c)
    except (OSError, ValueError):
        pass
    finally:
        try:
            c.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        c.close()


s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1])))
s.listen(100)
print("ready", flush=True)
while True:
    threading.Thread(target=run, args=(s.accept()[0],), daemon=True).start()
