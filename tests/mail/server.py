#!/usr/bin/env python3
"""A mail server for tests: IMAP and SMTP, everything in memory, for "ada" and "bob".

    python3 -I tests/mail/server.py FOLDER [--without WORD,WORD] [--mood WORD] [--password WORD]

Makes a key and a certificate in FOLDER with openssl, starts, and writes FOLDER/ports:
{"imaps": .., "imap": .., "smtps": .., "smtp": .., "plain": .., "sum": ".."}. imap and smtp begin
unencrypted and know STARTTLS, "plain" is IMAP without any TLS. The password is in FOLDER/pw. It ends when FOLDER/stop is there, or FOLDER is gone.

--without leaves out what a server can do besides (KEYWORDS: marks with names of our own): UIDPLUS, MOVE, IDLE, CONDSTORE, LITERAL+,
SASL-IR, SPECIAL-USE, AUTH=PLAIN, STARTTLS. Moods, for servers that do not mean well or break:
  inject    says more behind the OK of STARTTLS, unencrypted
  garbage   answers a FETCH with nonsense
  huge      announces a piece of a million gigabytes
  deep      sends brackets in brackets in brackets
  cut       hangs up in the middle of a mail
  unsure    hangs up when it has got a mail to send, before it says so
  silent    says nothing to a FETCH
  full      has no room left
"""
import base64, datetime, email, hashlib, json, os, re, socket, ssl, subprocess, sys, threading, time

PASSWORD = 'engine pass"\\wörd'
CAN = ["IMAP4rev1", "SASL-IR", "LITERAL+", "IDLE", "UIDPLUS", "MOVE", "CONDSTORE", "LIST-EXTENDED", "SPECIAL-USE", "AUTH=PLAIN", "STARTTLS"]
LOCK = threading.RLock()
MOST = 6000000


class Mail:
    def __init__(self, uid, data, flags, when, seq):
        self.uid, self.data, self.flags, self.when, self.seq = uid, data, set(flags), when, seq


class Folder:
    def __init__(self, use=""):
        self.use, self.next, self.valid, self.mails, self.seq = use, 1, int(time.time()) % 1000000 + 1, [], 1
        self.gone = 0

    def add(self, data, flags=(), when=None):
        with LOCK:
            self.seq += 1
            m = Mail(self.next, data, flags, when or datetime.datetime.now(datetime.timezone.utc), self.seq)
            self.next += 1
            self.mails.append(m)
            return m.uid


class World:
    def __init__(self, without, mood):
        self.can, self.mood = [c for c in CAN if c not in without], mood
        self.keeps = "KEYWORDS" not in without      # marks that are not those of IMAP itself
        self.boxes = {u: {"INBOX": Folder(), "Drafts": Folder("\\Drafts"), "Sent": Folder("\\Sent"), "Trash": Folder("\\Trash"), "Junk": Folder("\\Junk")} for u in ("ada", "bob")}
        self.sent = []


class Gone(Exception):
    pass


class Line:
    def __init__(self, sock, context, tls):
        self.sock, self.context, self.f = sock, context, None
        self.secure = False
        if tls: self.start_tls()
        else: self.f = sock.makefile("rb")

    def start_tls(self):
        self.sock = self.context.wrap_socket(self.sock, server_side=True)
        self.f = self.sock.makefile("rb")
        self.secure = True

    def line(self):
        b = self.f.readline(100000)
        if not b.endswith(b"\n"): raise Gone
        return b.rstrip(b"\r\n")

    def piece(self, n):
        b = self.f.read(n)
        if len(b) < n: raise Gone
        return b

    def say(self, b):
        self.sock.sendall(b if isinstance(b, bytes) else b.encode())


def words(b):
    """What a client says, with its pieces taken out: a list of str, bytes and lists."""
    out, stack, i = [], [], 0
    here = out
    while i < len(b):
        c = b[i]
        if isinstance(c, bytes): here.append(c); i += 1; continue
        ch = chr(c)
        if ch == " ": i += 1
        elif ch == "(": stack.append(here); new = []; here.append(new); here = new; i += 1
        elif ch == ")": here = stack.pop(); i += 1
        elif ch == '"':
            s, i = bytearray(), i + 1
            while b[i] != 34:
                if b[i] == 92: i += 1
                s.append(b[i]); i += 1
            here.append(bytes(s)); i += 1
        else:
            s, deep = bytearray(), 0
            while i < len(b) and not isinstance(b[i], bytes) and (deep or chr(b[i]) not in ' ()"'):
                if chr(b[i]) == "[": deep += 1
                if chr(b[i]) == "]": deep -= 1
                s.append(b[i]); i += 1
            here.append(s.decode("latin-1"))
    return out


def text(w):
    return w.decode("utf-8") if isinstance(w, bytes) else w


def quoted(t):
    return '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'


def chosen(folder, spec):
    top = max([m.uid for m in folder.mails], default=0)
    want = set()
    for part in spec.split(","):
        a, _, b = part.partition(":")
        a = top if a == "*" else int(a)
        b = a if not b else top if b == "*" else int(b)
        want |= {m.uid for m in folder.mails if min(a, b) <= m.uid <= max(a, b)}
    return [m for m in folder.mails if m.uid in want]


class Imap:
    def __init__(self, world, line):
        self.w, self.l, self.user, self.here, self.name, self.write = world, line, None, None, "", True
        self.known = []

    def can(self):
        c = [x for x in self.w.can if x != "STARTTLS" or not self.l.secure and self.l.context]
        if not self.l.secure and self.l.context: c = [x for x in c if not x.startswith("AUTH=")] + ["LOGINDISABLED"]
        return " ".join(c)

    def command(self):
        """One question with its pieces, as a list of numbers and bytes."""
        out = []
        while True:
            b = self.l.line()
            m = re.search(rb"\{(\d+)(\+?)\}$", b)
            if not m: return out + list(b)
            out += list(b[:m.start()])
            if not m[2]: self.l.say("+ go on\r\n")
            out.append(self.l.piece(int(m[1])))

    def run(self):
        self.l.say(f"* OK [CAPABILITY {self.can()}] made up for tests\r\n")
        while True:
            w = words(self.command())
            if not w: continue
            tag, name = w[0], w[1].upper()
            args = w[2:]
            if name == "UID": name, args = "UID_" + args[0].upper(), args[1:]
            do = getattr(self, "do_" + name.replace("-", "_"), None)
            if name in ("MOVE", "UID_MOVE") and "MOVE" not in self.w.can or name == "IDLE" and "IDLE" not in self.w.can: do = None
            if name == "UID_EXPUNGE" and "UIDPLUS" not in self.w.can: do = None
            if not do: self.l.say(f"{tag} BAD unknown\r\n"); continue
            if not self.user and name not in ("CAPABILITY", "STARTTLS", "LOGIN", "AUTHENTICATE", "LOGOUT", "NOOP"):
                self.l.say(f"{tag} BAD log in first\r\n"); continue
            with LOCK if name != "IDLE" else threading.Lock():
                answer = do(*args)
                if self.here and name not in ("SELECT", "EXAMINE"): self.tell()
            if answer is not None: self.l.say(f"{tag} {answer}\r\n")
            if name == "STARTTLS" and answer.startswith("OK"):
                if self.w.mood == "inject": self.l.say("* CAPABILITY IMAP4rev1 AUTH=PLAIN\r\na2 OK said by somebody else\r\n"); time.sleep(.3)
                self.l.start_tls()
            if name == "LOGOUT": raise Gone

    def tell(self):
        """What has changed since the last answer."""
        now = [m.uid for m in self.here.mails]
        for i in range(len(self.known) - 1, -1, -1):
            if self.known[i][0] not in now:
                self.l.say(f"* {i + 1} EXPUNGE\r\n"); del self.known[i]
        old = {u: q for u, q in self.known}
        for i, m in enumerate(self.here.mails):
            if m.uid in old and old[m.uid] != m.seq: self.l.say(f"* {i + 1} FETCH (FLAGS ({' '.join(sorted(m.flags))}))\r\n")
        if len(now) != len(old): self.l.say(f"* {len(now)} EXISTS\r\n")
        self.known = [(m.uid, m.seq) for m in self.here.mails]

    def box(self, w):
        name = text(w)
        return "INBOX" if name.upper() == "INBOX" else name

    def do_CAPABILITY(self): self.l.say(f"* CAPABILITY {self.can()}\r\n"); return "OK that is all"
    def do_NOOP(self): return "OK nothing"
    def do_LOGOUT(self): self.l.say("* BYE see you\r\n"); return "OK gone"
    def do_STARTTLS(self): return "OK go on" if "STARTTLS" in self.w.can and not self.l.secure and self.l.context else "BAD no"

    def enter(self, user, password):
        if not self.l.secure and self.l.context: return "NO [PRIVACYREQUIRED] not without TLS"
        if user not in self.w.boxes or password != PASSWORD: return "NO [AUTHENTICATIONFAILED] wrong name or password"
        self.user = self.w.boxes[user]
        return f"OK [CAPABILITY {self.can()}] hello {user}"

    def do_LOGIN(self, user, password): return self.enter(text(user), text(password))

    def do_AUTHENTICATE(self, kind, first=None):
        if "AUTH=PLAIN" not in self.w.can or kind.upper() != "PLAIN" or first and "SASL-IR" not in self.w.can: return "BAD not known here"
        if not first: self.l.say("+ \r\n"); first = self.l.line().decode()
        _, user, password = base64.b64decode(first).decode().split("\0")
        return self.enter(user, password)

    def do_LIST(self, ref, pattern, *more):
        if more and "LIST-EXTENDED" not in self.w.can: return "BAD too much"
        for n, f in self.user.items():
            self.l.say(f'* LIST ({f.use if "SPECIAL-USE" in self.w.can else ""}) "/" {quoted(n)}\r\n')
        return "OK those are all"

    def do_STATUS(self, name, items):
        f = self.user.get(self.box(name))
        if not f: return "NO [NONEXISTENT] no such folder"
        v = {"MESSAGES": len(f.mails), "UNSEEN": len([m for m in f.mails if "\\Seen" not in m.flags]), "UIDNEXT": f.next, "UIDVALIDITY": f.valid}
        self.l.say(f"* STATUS {quoted(self.box(name))} ({' '.join(f'{i} {v[i.upper()]}' for i in items)})\r\n")
        return "OK"

    def do_CREATE(self, name):
        n = self.box(name)
        if n in self.user: return "NO [ALREADYEXISTS] it is there"
        if self.w.mood == "full": return "NO [OVERQUOTA] no room"
        self.user[n] = Folder(); self.user[n].valid += len(self.user)
        return "OK made"

    def do_DELETE(self, name): return "OK removed" if self.user.pop(self.box(name), None) else "NO [NONEXISTENT] no such folder"

    def do_RENAME(self, a, b):
        if self.box(a) not in self.user or self.box(b) in self.user: return "NO that cannot be"
        self.user[self.box(b)] = self.user.pop(self.box(a))
        return "OK renamed"

    def do_SELECT(self, name, how=None, write=True):
        f = self.user.get(self.box(name))
        self.here = None
        if not f: return "NO [NONEXISTENT] no such folder"
        more = " \\*" if self.w.keeps else ""
        self.here, self.write, self.known = f, write, [(m.uid, m.seq) for m in f.mails]
        self.l.say(f"* {len(f.mails)} EXISTS\r\n* 0 RECENT\r\n* FLAGS (\\Answered \\Flagged \\Deleted \\Seen \\Draft)\r\n* OK [PERMANENTFLAGS (\\Answered \\Flagged \\Deleted \\Seen \\Draft{more})] those\r\n"
                   f"* OK [UIDVALIDITY {f.valid}] ok\r\n* OK [UIDNEXT {f.next}] ok\r\n")
        if "CONDSTORE" in self.w.can: self.l.say(f"* OK [HIGHESTMODSEQ {f.seq}] ok\r\n")
        return "OK [READ-WRITE] open" if write else "OK [READ-ONLY] open"

    def do_EXAMINE(self, name, more=None): return self.do_SELECT(name, more, False)

    def do_UID_FETCH(self, spec, items, more=None):
        items = items if isinstance(items, list) else [items]
        mood = self.w.mood
        if mood == "silent": time.sleep(3600)
        if mood == "garbage": self.l.say(b"* 1 FETCH (UID 1 FLAGS (\\Seen BODY[] \"x\r\n"); return "OK"
        if mood == "huge": self.l.say("* 1 FETCH (UID 1 BODY[] {1000000000000000}\r\nabc"); return None
        if mood == "deep": self.l.say("* 1 FETCH " + "(" * 90000 + "\r\n"); return None
        since = int(more[1]) if more else -1
        for m in chosen(self.here, spec):
            if m.seq <= since: continue
            out = []
            wanted = list(items)
            while wanted:
                i = wanted.pop(0).upper()
                if i == "UID": out.append(f"UID {m.uid}".encode())
                elif i == "FLAGS": out.append(f"FLAGS ({' '.join(sorted(m.flags))})".encode())
                elif i == "RFC822.SIZE": out.append(f"RFC822.SIZE {len(m.data)}".encode())
                elif i == "INTERNALDATE": out.append(m.when.strftime('INTERNALDATE "%d-%b-%Y %H:%M:%S %z"').encode())
                elif i == "BODY.PEEK[]":
                    if mood == "cut":
                        self.l.say(f"* 1 FETCH (UID {m.uid} BODY[] {{{len(m.data)}}}\r\n".encode() + m.data[:len(m.data) // 2]); raise Gone
                    out.append(f"BODY[] {{{len(m.data)}}}\r\n".encode() + m.data)
                elif i.startswith("BODY.PEEK[HEADER.FIELDS"):
                    names = re.search(r"\((.*)\)", i)[1].split()
                    head = re.split(rb"\r\n\r\n", m.data, maxsplit=1)[0] + b"\r\n"
                    got = b"".join(f for f in re.findall(rb"[^\r\n]+\r\n(?:[ \t][^\r\n]*\r\n)*", head) if f.split(b":")[0].decode("latin-1").upper() in names) + b"\r\n"
                    out.append(f"BODY[HEADER.FIELDS ({' '.join(names)})] {{{len(got)}}}\r\n".encode() + got)
                else: return f"BAD {i}"
            if more: out.append(f"MODSEQ ({m.seq})".encode())
            self.l.say(f"* {self.here.mails.index(m) + 1} FETCH (".encode() + b" ".join(out) + b")\r\n")
        return "OK those"

    def changed(self, m):
        self.here.seq += 1
        m.seq = self.here.seq
        self.known = [(u, m.seq if u == m.uid else q) for u, q in self.known]

    def do_UID_STORE(self, spec, how, flags):
        if not self.write: return "NO only to be read"
        if not self.w.keeps and [x for x in flags if x[0] != "\\"]: return "NO no such marks here"
        for m in chosen(self.here, spec):
            new = m.flags | set(flags) if how[0] == "+" else m.flags - set(flags) if how[0] == "-" else set(flags)
            if new != m.flags: m.flags = new; self.changed(m)
        return "OK stored"

    def do_UID_SEARCH(self, *w):
        w = list(w)
        if w and text(w[0]).upper() == "CHARSET": w = w[2:]
        got = list(self.here.mails)
        def body(m): return " ".join(p.get_payload(decode=True).decode("utf-8", "replace") for p in email.message_from_bytes(m.data).walk() if p.get_content_maintype() == "text")
        def head(m, n): return str(email.header.make_header(email.header.decode_header(email.message_from_bytes(m.data).get(n, ""))))
        while w:
            k = text(w.pop(0)).upper()
            if k == "ALL": continue
            if k in ("SEEN", "FLAGGED", "DELETED", "ANSWERED", "DRAFT"): got = [m for m in got if "\\" + k.capitalize() in m.flags]
            elif k == "UNSEEN": got = [m for m in got if "\\Seen" not in m.flags]
            elif k in ("BODY", "TEXT", "SUBJECT", "FROM", "TO"):
                v = text(w.pop(0)).lower()
                got = [m for m in got if v in (body(m) if k == "BODY" else body(m) + " ".join(head(m, h) for h in ("Subject", "From", "To")) if k == "TEXT" else head(m, k)).lower()]
            else: return f"BAD search for {k}"
        self.l.say("* SEARCH" + "".join(f" {m.uid}" for m in got) + "\r\n")
        return "OK found"

    def put(self, spec, name, move):
        f = self.user.get(self.box(name))
        if not f: return "NO [TRYCREATE] no such folder"
        if self.w.mood == "full": return "NO [OVERQUOTA] no room"
        ms = chosen(self.here, spec)
        new = [f.add(m.data, m.flags, m.when) for m in ms]
        code = f"[COPYUID {f.valid} {','.join(str(m.uid) for m in ms)} {','.join(map(str, new))}]" if "UIDPLUS" in self.w.can and ms else ""
        if move:
            self.here.mails[:] = [m for m in self.here.mails if m not in ms]
            if code: self.l.say(f"* OK {code} moved\r\n")
            return "OK moved"
        return f"OK {code} copied"

    def do_UID_COPY(self, spec, name): return self.put(spec, name, False)
    def do_UID_MOVE(self, spec, name): return self.put(spec, name, True)

    def do_UID_EXPUNGE(self, spec):
        ms = [m for m in chosen(self.here, spec) if "\\Deleted" in m.flags]
        self.here.mails[:] = [m for m in self.here.mails if m not in ms]
        return "OK gone"

    def do_EXPUNGE(self):
        self.here.mails[:] = [m for m in self.here.mails if "\\Deleted" not in m.flags]
        return "OK gone"

    def do_APPEND(self, name, *w):
        f = self.user.get(self.box(name))
        if not f: return "NO [TRYCREATE] no such folder"
        if self.w.mood == "full": return "NO [OVERQUOTA] no room"
        uid = f.add(w[-1], w[0] if isinstance(w[0], list) else [])
        return f"OK [APPENDUID {f.valid} {uid}] put" if "UIDPLUS" in self.w.can else "OK put"

    def do_IDLE(self):
        self.l.say("+ idling\r\n")
        self.l.sock.settimeout(.1)
        try:
            while True:
                with LOCK: self.tell()
                try:
                    if self.l.sock.recv(100).strip().upper() == b"DONE": return "OK awake"
                    raise Gone
                except (TimeoutError, ssl.SSLWantReadError): pass
        finally: self.l.sock.settimeout(None)


def smtp(world, l):
    def say(t): l.say(t + "\r\n")
    say("220 made up ESMTP")
    user, frm, to = None, None, []
    while True:
        t = l.line().decode("utf-8", "replace")
        k = t.upper()
        if k.startswith("EHLO"):
            say("250-made up")
            say(f"250-SIZE {MOST}")
            if not l.secure and "STARTTLS" in world.can: say("250-STARTTLS")
            if l.secure: say("250-AUTH " + ("PLAIN LOGIN" if "AUTH=PLAIN" in world.can else "LOGIN"))
            say("250 8BITMIME")
        elif k == "STARTTLS":
            say("220 go on" + ("\r\n250-injected\r\n250 AUTH PLAIN" if world.mood == "inject" else ""))
            if world.mood == "inject": time.sleep(.3)
            l.start_tls(); user = None
        elif k.startswith("AUTH") and l.secure:
            if k.startswith("AUTH PLAIN "): _, u, p = base64.b64decode(t[11:]).decode().split("\0")
            else:
                say("334 VXNlcm5hbWU6"); u = base64.b64decode(l.line()).decode()
                say("334 UGFzc3dvcmQ6"); p = base64.b64decode(l.line()).decode()
            if u in world.boxes and p == PASSWORD: user = u; say("235 2.7.0 welcome")
            else: say("535 5.7.8 wrong name or password")
        elif k.startswith("MAIL FROM:"):
            if not user: say("530 5.7.0 log in first"); continue
            frm, to = re.search(r"<(.*?)>", t)[1], []
            say("452 4.3.1 no room left" if world.mood == "full" else "250 2.1.0 ok" if frm == user + "@example.org" or user == "ada" and frm.lower() == "office@example.org" else f"553 5.7.1 {frm} is not your address")
        elif k.startswith("RCPT TO:"):
            a = re.search(r"<(.*?)>", t)[1]
            who, _, host = a.partition("@")
            if host == "example.org" and who not in world.boxes: say("550 5.1.1 nobody of that name lives here")
            else: to.append(a); say("250 2.1.5 ok")
        elif k == "DATA":
            say("354 go on")
            data = []
            while True:
                b = l.line()
                if b == b".": break
                data.append(b[1:] if b.startswith(b".") else b)
            if world.mood == "unsure": raise Gone
            data = b"\r\n".join(data) + b"\r\n"
            with LOCK:
                world.sent.append((frm, to, data))
                for a in to:
                    who, _, host = a.partition("@")
                    if host == "example.org": world.boxes[who]["INBOX"].add(b"Received: from [127.0.0.1] by made up; Thu, 1 Jan 2026 10:00:00 +0000\r\n" + data)
            say("250 2.0.0 taken")
        elif k == "RSET": frm, to = None, []; say("250 2.0.0 ok")
        elif k == "QUIT": say("221 2.0.0 bye"); raise Gone
        else: say("500 5.5.1 unknown")


def serve(sock, work):
    while True:
        try: s, _ = sock.accept()
        except OSError: return
        def one(s=s):
            try: work(s)
            except (Gone, OSError, ssl.SSLError): pass
            except Exception as e: print(f"server: {type(e).__name__}: {e}", file=sys.stderr, flush=True)
            finally:
                try: s.close()
                except OSError: pass
        threading.Thread(target=one, daemon=True).start()


def main():
    global PASSWORD
    d, rest = sys.argv[1], sys.argv[2:]
    without, mood, host = [], "", "127.0.0.1"
    while rest:
        k = rest.pop(0)
        if k == "--without": without = rest.pop(0).split(",")
        elif k == "--mood": mood = rest.pop(0)
        elif k == "--listen": host = rest.pop(0)
        elif k == "--password": PASSWORD = rest.pop(0)
    subprocess.run(["openssl", "req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1", "-nodes", "-keyout", d + "/key.pem", "-out", d + "/cert.pem", "-days", "30",
                    "-subj", "/CN=localhost", "-addext", "subjectAltName=DNS:localhost"], check=True, capture_output=True)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(d + "/cert.pem", d + "/key.pem")
    der = ssl.PEM_cert_to_DER_cert(open(d + "/cert.pem").read())
    world = World(without, mood)
    ports = {"sum": ":".join(f"{b:02x}" for b in hashlib.sha256(der).digest())}
    for name, work in {"imaps": lambda s: Imap(world, Line(s, context, True)).run(), "imap": lambda s: Imap(world, Line(s, context, False)).run(), "plain": lambda s: Imap(world, Line(s, None, False)).run(),
                       "smtps": lambda s: smtp(world, Line(s, context, True)), "smtp": lambda s: smtp(world, Line(s, context, False))}.items():
        import random
        while True:
            sock = socket.socket()
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try: sock.bind((host, random.randint(10000, 32000)))
            except OSError: sock.close(); continue
            break
        sock.listen(50)
        ports[name] = sock.getsockname()[1]
        threading.Thread(target=serve, args=(sock, work), daemon=True).start()
    with open(d + "/pw", "w") as f: f.write(PASSWORD)
    with open(d + "/pw.sum", "w") as f: json.dump(ports["sum"], f)
    with open(d + "/ports.new", "w") as f: json.dump(ports, f)
    os.rename(d + "/ports.new", d + "/ports")
    while os.path.isdir(d) and not os.path.exists(d + "/stop") and os.getppid() != 1: time.sleep(.2)


main()
