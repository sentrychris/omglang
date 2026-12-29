"""A WebSocket server for tests/websocket.sh, with nothing but Python's own modules: server.py PORT.

It says everything again. The path says what it does besides, see `serve`.
"""
import base64
import hashlib
import socketserver
import struct
import sys
import time
import zlib


class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


class Visitor(socketserver.StreamRequestHandler):
    def handle(self):
        try:
            self.serve()
        except (OSError, EOFError):
            pass

    def frame(self, first, data):
        n = len(data)
        head = bytes([first, n]) if n < 126 else struct.pack(">BBH", first, 126, n) if n < 65536 else struct.pack(">BBQ", first, 127, n)
        self.wfile.write(head + data)

    def read(self, n):
        data = self.rfile.read(n)
        if len(data) < n:
            raise EOFError
        return data

    def read_frame(self):
        first, second = self.read(2)
        n = second & 127
        if n == 126:
            n, = struct.unpack(">H", self.read(2))
        elif n == 127:
            n, = struct.unpack(">Q", self.read(8))
        assert second & 128, "a client masks what it sends"
        key = self.read(4)
        data = self.read(n)
        whole = int.from_bytes(data, "big") ^ int.from_bytes((key * (n // 4 + 1))[:n], "big")
        return first, whole.to_bytes(n, "big")

    def serve(self):
        path = self.rfile.readline().decode().split(" ")[1]
        headers = {}
        while True:
            line = self.rfile.readline().decode("latin-1").strip()
            if not line:
                break
            name, value = line.split(":", 1)
            headers[name.lower()] = value.strip()
        if path == "/page":
            return self.wfile.write(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nhi")
        if path == "/moved":
            return self.wfile.write(b"HTTP/1.1 302 Found\r\nLocation: ws://example.org/new\r\nContent-Length: 0\r\n\r\n")
        if path == "/nothing":
            return None
        if path == "/late":
            return time.sleep(3)
        key = headers["sec-websocket-key"] + ("x" if path == "/key" else "")
        proof = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
        lines = ["HTTP/1.1 101 Go on", "upgrade: WebSocket", "connection: Upgrade", "sec-websocket-accept: " + proof]
        offered = headers.get("sec-websocket-protocol", "").split(", ")
        if path == "/other":
            lines.append("Sec-WebSocket-Protocol: other")
        elif "chat" in offered:
            lines.append("Sec-WebSocket-Protocol: chat")
        # /keep copies from earlier messages, /small wants a small window from us.
        packs = path in ("/keep", "/small") and "permessage-deflate" in headers.get("sec-websocket-extensions", "")
        bits = 9 if path == "/small" else 15
        if packs:
            lines.append("Sec-WebSocket-Extensions: permessage-deflate" + ("; server_no_context_takeover; client_max_window_bits=9" if path == "/small" else ""))
        if path == "/forced":
            lines.append("Sec-WebSocket-Extensions: x-other")
        reply = ("\r\n".join(lines) + "\r\n\r\n").encode()
        if path == "/early":
            reply += b"\x81\x05early"
        self.wfile.write(reply)
        if path == "/silent":
            return time.sleep(5)
        if path == "/cut":
            return self.wfile.write(b"\x81\x05hel")
        if path == "/rude":
            self.wfile.write(b"\x81\x02ok\x83\x00")
            return self.told()
        if path == "/pings":
            self.frame(0x89, b"there?")
            first, data = self.read_frame()
            return self.end(0x81, b"%d %s" % (first, data))
        if path == "/headers":
            keep = ("origin", "user-agent", "authorization", "x-a", "sec-websocket-extensions", "sec-websocket-version")
            return self.end(0x81, "; ".join(k + "=" + headers[k] for k in keep if k in headers).encode())

        packer = zlib.compressobj(6, zlib.DEFLATED, -15)
        unpacker = zlib.decompressobj(-bits)
        kind, message, packed = 0, b"", False
        while True:
            first, data = self.read_frame()
            if first & 15 == 8:
                return self.frame(0x88, data)
            if first & 15 == 9:
                self.frame(0x8A, data)
                continue
            if first & 15 == 10:
                continue
            if first & 15:
                kind, message, packed = first & 15, b"", bool(first & 64)
            message += data
            if not first & 128:
                continue
            if packed:
                message = unpacker.decompress(message + b"\0\0\xff\xff")
            if message[:4] == b"how?":
                message = b"packed" if packed else b"not packed"
            if path == "/slow":
                # In two frames with a ping between them, and each byte by itself.
                whole = bytes([kind, 1]) + message[:1] + b"\x89\x00\x80" + bytes([len(message) - 1]) + message[1:]
                for b in whole:
                    self.wfile.write(bytes([b]))
                    time.sleep(0.005)
            elif packs:
                out = (packer.compress(message) + packer.flush(zlib.Z_SYNC_FLUSH))[:-4]
                self.frame(0xC0 | kind, out)
                if path == "/small":
                    packer = zlib.compressobj(6, zlib.DEFLATED, -15)
            else:
                self.frame(0x80 | kind, message)

    def end(self, first, data):
        self.frame(first, data)
        self.frame(0x88, b"\x03\xe9going away")
        self.read_frame()

    # What we were told when we broke the rules goes to the log.
    def told(self):
        first, data = self.read_frame()
        print("told", first & 15, struct.unpack(">H", data[:2])[0], data[2:].decode(), flush=True)


if __name__ == "__main__":
    server = Server(("127.0.0.1", int(sys.argv[1])), Visitor)
    print("ready", flush=True)
    server.serve_forever()
