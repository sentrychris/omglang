#!/usr/bin/env python3
"""TLS in front of a made-up scanner or printer: tls.py PORT-OF-THE-SCANNER CERT KEY PORT

Says "ready" when it listens on PORT. What comes in goes on without TLS, with one more line,
"X-Hidden: yes", in each question."""

import re
import socket
import ssl
import sys
import threading

target, cert, key = int(sys.argv[1]), sys.argv[2], sys.argv[3]
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(cert, key)
door = socket.create_server(("127.0.0.1", int(sys.argv[4])))
print("ready", flush=True)


def onward(source, goal, change):
    try:
        while True:
            b = source.recv(65536)
            if not b:
                break
            goal.sendall(re.sub(rb"( HTTP/1\.1\r\n)", rb"\1X-Hidden: yes\r\n", b) if change else b)
    except OSError:
        pass
    for s in (source, goal):
        try:
            s.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass


def serve(plain):
    try:
        client = context.wrap_socket(plain, server_side=True)
    except (OSError, ssl.SSLError):
        return
    try:
        there = socket.create_connection(("127.0.0.1", target))
    except OSError:
        client.close()
        return
    threading.Thread(target=onward, args=(client, there, True), daemon=True).start()
    onward(there, client, False)


while True:
    threading.Thread(target=serve, args=(door.accept()[0],), daemon=True).start()
