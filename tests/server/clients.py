# Python's http.client and urllib with a server of std/http (same.omg): several requests on one
# connection, a body in chunks, an answer in pieces, a packed one, a part of a file.
#
#   clients.py PORT
import gzip
import http.client
import json
import sys
import threading
import urllib.parse
import urllib.request

port = int(sys.argv[1])
bad = 0


def check(name, got, want):
    global bad
    if got != want:
        bad += 1
        print(f"{name}: {got!r} and not {want!r}")


c = http.client.HTTPConnection("127.0.0.1", port, timeout=20)
c.request("GET", "/a%20b?x=1")
r = c.getresponse()
check("a request", (r.status, r.read()), (200, f"GET /a%20b host=127.0.0.1:{port} x= body=".encode()))
socket = c.sock
c.request("POST", "/p", body=b"hello")
r = c.getresponse()
check("a body", r.read().split(b"body=")[1], b"hello")
c.request("POST", "/p", body=iter([b"one ", b"two"]), encode_chunked=True, headers={"Transfer-Encoding": "chunked"})
r = c.getresponse()
check("a body in chunks", r.read().split(b"body=")[1], b"one%20two")
c.request("HEAD", "/long")
r = c.getresponse()
check("HEAD", (r.status, r.getheader("content-length"), r.read()), (200, "2200", b""))
c.request("GET", "/long", headers={"Accept-Encoding": "gzip"})
r = c.getresponse()
check("packed", (r.getheader("content-encoding"), gzip.decompress(r.read())), ("gzip", b"the same words again. " * 100))
c.request("GET", "/files/talk.omg", headers={"Range": "bytes=3-5"})
r = c.getresponse()
check("a part of a file", (r.status, r.read()), (206, open("tests/server/talk.omg", "rb").read()[3:6]))
whole = open("tests/server/talk.omg", "rb").read()
c.request("GET", "/files/talk.omg", headers={"Accept-Encoding": "gzip"})
r = c.getresponse()
check("a packed file", (r.getheader("transfer-encoding"), gzip.decompress(r.read()) == whole), ("chunked", True))
c.request("PUT", "/json", body=json.dumps({"a": ["é", 1.5, None]}))
r = c.getresponse()
check("JSON", json.loads(r.read()), {"a": ["é", 1.5, None]})
c.request("POST", "/form", body=urllib.parse.urlencode({"a": "1 & 2", "é": "%"}), headers={"Cookie": "sid=31"})
r = c.getresponse()
check("a form", json.loads(r.read()), [{"a": "1 & 2", "é": "%"}, {"sid": "31"}, {}])
check("all on one connection", c.sock is socket, True)
c.close()
with urllib.request.urlopen(f"http://127.0.0.1:{port}/go?to=/there") as r:
    check("a redirect that urllib follows", r.read().split()[1], b"/there")


def many(i):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=60)
    for k in range(50):
        c.request("POST", f"/{i}/{k}", body=f"{i}-{k}" * (k * 10))
        got = c.getresponse().read()
        check("one of many", got, f"POST /{i}/{k} host=127.0.0.1:{port} x= body={f'{i}-{k}' * (k * 10)}".encode())
    c.close()


threads = [threading.Thread(target=many, args=(i,)) for i in range(20)]
for t in threads:
    t.start()
for t in threads:
    t.join()
print("all as it should be" if bad == 0 else f"{bad} wrong")
