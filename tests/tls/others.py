# Python's ssl as a client of a server on std/tls ("web"): others.py PKI PORT
import socket
import ssl
import sys

for version in (ssl.TLSVersion.TLSv1_3, ssl.TLSVersion.TLSv1_2):
    c = ssl.create_default_context(cafile=sys.argv[1] + "/ca.pem")
    c.minimum_version = c.maximum_version = version
    c.set_alpn_protocols(["http/1.1"])
    s = c.wrap_socket(socket.create_connection(("127.0.0.1", int(sys.argv[2])), 10), server_hostname="site.test")
    s.sendall(b"GET / HTTP/1.1\r\n\r\n")
    all = b""
    while b := s.recv(4096):
        all += b
    print(s.version(), s.selected_alpn_protocol(), all.count(b"visitor none"))
