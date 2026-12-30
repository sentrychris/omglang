"""A server for mails, for tests/library/smtp.sh. It is strict: bare CR or LF, commands in the wrong order and lines that are too long
are errors, and passwords only count after encryption.

    python3 -I tests/library/smtp/server.py FOLDER

FOLDER has cert.pem and key.pem. It writes FOLDER/ports ({"tls": .., "starttls": .., ...}, one port for each manner), and each mail as
one line of FOLDER/mails: {"port", "tls", "user", "from", "to", "options", "bytes", "sha", "parts"}. It ends when FOLDER/stop is there
or after two minutes.
"""
import base64, email, email.policy, hashlib, json, os, re, socket, ssl, sys, threading, time

folder = sys.argv[1]
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(folder + "/cert.pem", folder + "/key.pem")
lock = threading.Lock()


class Gone(Exception):
    pass


class Talk:
    def __init__(self, sock, manner):
        self.sock, self.manner, self.buffer, self.tls, self.user = sock, manner, b"", False, None
        if manner == "tls": self.encrypt()

    def encrypt(self):
        self.sock = context.wrap_socket(self.sock, server_side=True)
        self.tls = True

    def more(self):
        b = self.sock.recv(65536)
        if not b: raise Gone
        self.buffer += b

    def line(self):
        while b"\r\n" not in self.buffer: self.more()
        line, self.buffer = self.buffer.split(b"\r\n", 1)
        if b"\r" in line or b"\n" in line or len(line) > 2000: raise Gone
        return line.decode()

    def say(self, *lines):
        out = [t[:3] + ("-" if i + 1 < len(lines) else " ") + t[4:] for i, t in enumerate(lines)]
        self.sock.sendall(("\r\n".join(out) + "\r\n").encode())

    def run(self):
        if self.manner == "silent": time.sleep(5); return
        self.say("220 localhost ESMTP")
        sender, to, options = None, [], []
        while True:
            line = self.line()
            word, _, rest = line.partition(" ")
            if word == "EHLO":
                sender, to = None, []
                can = ["localhost", "SIZE 30000000", "8BITMIME", "ENHANCEDSTATUSCODES"]
                if self.manner != "slow": can.append("PIPELINING")
                if self.tls: can.append("AUTH LOGIN" if self.manner == "starttls" else "AUTH PLAIN LOGIN")
                elif self.manner in ("starttls", "inject"): can.append("STARTTLS")
                self.say(*["250 " + c for c in can])
            elif word == "STARTTLS":
                if self.manner == "inject": self.sock.sendall(b"220 go on\r\n250 not from the server\r\n"); time.sleep(0.3); return
                self.say("220 go on")
                if self.buffer: raise Gone
                self.encrypt()
            elif word == "AUTH":
                if not self.tls: self.say("538 5.7.11 encryption first"); continue
                way, _, first = rest.partition(" ")
                if way == "PLAIN": _, user, password = base64.b64decode(first, validate=True).split(b"\0")
                else:
                    self.say("334 VXNlcm5hbWU6"); user = base64.b64decode(self.line(), validate=True)
                    self.say("334 UGFzc3dvcmQ6"); password = base64.b64decode(self.line(), validate=True)
                if (user.decode(), password.decode()) == ("ada", 'pass"\\wörd'): self.user = "ada"; self.say("235 2.7.0 welcome")
                else: self.say("535 5.7.8 wrong name or password")
            elif word == "MAIL":
                m = re.fullmatch(r"FROM:<([^<> ]*)>((?: [A-Z0-9]+=[!-~]+)*)", rest)
                if sender is not None or not m: self.say("503 5.5.1 out of order"); continue
                if self.tls and not self.user: self.say("530 5.7.0 Authentication required"); continue
                sender, options = m[1], m[2].split()
                self.say("250 2.1.0 fine")
            elif word == "RCPT":
                m = re.fullmatch(r"TO:<([^<> ]+@[^<> ]+)>", rest)
                if sender is None or not m: self.say("503 5.5.1 out of order"); continue
                if m[1].startswith("nobody"): self.say("550 5.1.1 " + m[1] + " is not here"); continue
                to.append(m[1])
                self.say("250 2.1.5 fine")
            elif word == "DATA":
                if not to: self.say("503 5.5.1 for whom?"); continue
                self.say("354 go on")
                while b"\r\n.\r\n" not in self.buffer[-70000:]: self.more()
                data, self.buffer = self.buffer.split(b"\r\n.\r\n", 1)
                if self.manner == "breaks": return
                if re.search(rb"(?<!\r)\n|\r(?!\n)", data): self.say("554 5.6.0 a line without its end"); continue
                data = re.sub(rb"(?m)^\.", b"", data) + b"\r\n"
                self.keep(sender, to, options, data)
                if self.manner == "slow": time.sleep(1.2)
                if self.manner == "leaves": self.sock.sendall(b"250 2.0.0 taken\r\n421 4.4.2 too late\r\n"); return
                sender, to = None, []
                self.say("250 2.0.0 taken")
            elif word == "RSET": sender, to = None, []; self.say("250 2.0.0 forgotten")
            elif word == "QUIT": self.say("221 2.0.0 bye"); return
            else: self.say("500 5.5.2 what?")

    def keep(self, sender, to, options, data):
        m = email.message_from_bytes(data, policy=email.policy.default)
        parts = []
        for p in m.walk():
            if p.is_multipart(): continue
            b = p.get_payload(decode=True)
            parts.append([p.get_content_type(), p.get_filename(), len(b), hashlib.sha256(b).hexdigest()[:12]])
        with lock, open(folder + "/mails", "a", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps({"manner": self.manner, "tls": self.tls, "user": self.user, "from": sender, "to": to if len(to) < 9 else len(to), "size": options == [f"SIZE={len(data)}"] or options, "subject": str(m["Subject"]), "bcc": m["Bcc"], "parts": parts}, ensure_ascii=False) + "\n")


def serve(listener, manner):
    while True:
        sock, _ = listener.accept()
        def one(sock=sock):
            try:
                sock.settimeout(20)
                sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
                t = Talk(sock, manner)
                try: t.run()
                finally: t.sock.close()
            except (Gone, OSError): pass
        threading.Thread(target=one, daemon=True).start()


ports = {}
for manner in ("tls", "starttls", "plain", "inject", "silent", "breaks", "slow", "leaves"):
    listener = socket.create_server(("127.0.0.1", 0))
    ports[manner] = listener.getsockname()[1]
    threading.Thread(target=serve, args=(listener, manner), daemon=True).start()
unused = socket.socket(); unused.bind(("127.0.0.1", 0)); ports["nobody"] = unused.getsockname()[1]
with open(folder + "/ports.new", "w") as f: json.dump(ports, f)
os.replace(folder + "/ports.new", folder + "/ports")
end = time.time() + 120
while time.time() < end and not os.path.exists(folder + "/stop"): time.sleep(0.05)
