"""Computers that say nothing when somebody wants to connect, for tests/fetch.sh.

    python3 deaf.py PORT ADDRESS...      each ADDRESS is deaf; 127.0.0.1 at the same port is not

The queue of a socket that nobody accepts from is full, and Linux then drops what comes."""

import socket, sys, time

port = int(sys.argv[1])
kept = []
for address in sys.argv[2:]:
    s = socket.socket()
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind((address, port))
    s.listen(0)
    kept.append(s)
    for _ in range(3):
        c = socket.socket()
        c.setblocking(False)
        c.connect_ex((address, port))
        kept.append(c)
s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", port))
s.listen(50)
time.sleep(0.3)
print("ready", flush=True)
time.sleep(60)
