"""A small HTTP proxy for tests/fetch.sh: plain requests and CONNECT.

    python3 proxy.py PORT [user:password]

It says on its output what it was asked: the first line, and who asked."""

import base64, socket, sys, threading

wanted = "Basic " + base64.b64encode(sys.argv[2].encode()).decode() if len(sys.argv) > 2 else None
lock = threading.Lock()


def copy(a, b):
    try:
        while data := a.recv(65536):
            b.sendall(data)
        b.shutdown(socket.SHUT_WR)
    except OSError:
        pass


def serve(c):
    f = c.makefile("rb")
    while True:
        first = f.readline().decode().rstrip("\r\n")
        if not first:
            return
        lines = []
        while line := f.readline().decode("latin-1").rstrip("\r\n"):
            lines.append(line)
        headers = {k.lower(): v.strip() for k, v in (line.split(":", 1) for line in lines)}
        with lock:
            print(first, "|", headers.get("proxy-authorization", "nobody"), flush=True)
        size = int(headers.get("content-length", 0))
        body = f.read(size)
        if wanted and headers.get("proxy-authorization") != wanted:
            c.sendall(b"HTTP/1.1 407 Who are you\r\nProxy-Authenticate: Basic\r\nContent-Length: 0\r\n\r\n")
            continue
        method, address, _ = first.split()
        if method == "CONNECT":
            host, port = address.rsplit(":", 1)
            try:
                s = socket.create_connection((host, int(port)), 5)
            except OSError:
                c.sendall(b"HTTP/1.1 502 Nobody there\r\nContent-Length: 0\r\n\r\n")
                continue
            c.sendall(b"HTTP/1.1 200 Go on\r\n\r\n")
            threading.Thread(target=copy, args=(c, s), daemon=True).start()
            return copy(s, c)
        host, _, path = address.removeprefix("http://").partition("/")
        name, _, port = host.partition(":")
        s = socket.create_connection((name, int(port or 80)), 5)
        lines = [line for line in lines if not line.lower().startswith(("proxy-", "connection:"))]
        s.sendall("\r\n".join([f"{method} /{path} HTTP/1.1", *lines, "Connection: close", "", ""]).encode("latin-1") + body)
        # The answer goes on as it is, and says itself that this connection ends.
        copy(s, c)
        return


def run(c):
    try:
        serve(c)
    except (OSError, ValueError):
        pass
    finally:
        c.close()


s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1])))
s.listen(100)
print("ready", flush=True)
while True:
    threading.Thread(target=run, args=(s.accept()[0],), daemon=True).start()
