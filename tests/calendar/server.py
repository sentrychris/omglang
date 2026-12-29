#!/usr/bin/env python3
"""A server with calendars and address books for tests (CalDAV, CardDAV), everything in memory.

    python3 -I tests/calendar/server.py FOLDER [--without WORD,WORD] [--mood WORD] [--tls] [--password WORD]

Writes FOLDER/port when it listens (and FOLDER/sum with the certificate's SHA-256, with --tls),
FOLDER/log with each question, and ends when its input ends, or with --stay when FOLDER is gone.
For "ada" with the password in FOLDER/pw. It was written from the RFCs 4918, 4791, 6352 and 6578. --without leaves out what a
server can do besides:

  sync       no sync-collection, so everything has to be listed
  etag       a PUT is answered without an ETag, and what is kept differs from what was sent
  mark       no getctag and no sync-token among the properties
  multiget   no REPORT for several events, so each has to be asked for
  digest     Basic instead of Digest
  outbox     nobody can ask when others have time (RFC 6638)

FOLDER/busy says when others have no time, with lines such as "bo@example.org
BUSY-TENTATIVE 20270310T090000Z/PT1H,20270310T120000Z/20270310T130000Z". Whoever has no line in it is
not known here, and "bo@example.org FREE" has time for everything. FOLDER/outbox is another address
at which to ask for that, and FOLDER/lead one to which such a question is sent on.

A test can also write FOLDER/fail while it runs, with lines such as "GET /ada/cal/two 500":
questions of this kind for addresses with this in them get this answer, and so does an event
that is asked for among others.

Moods, for servers that do not mean well or break:

  garbage    answers with something that is no XML
  entities   XML with entities that become larger and larger
  deep       a million elements in each other
  huge       an answer that does not end
  cut        hangs up in the middle of an answer
  silent     says nothing
  circle     sends us in a circle
  away       sends us to another computer (evil.example), which wants the password
  open       sends us from https to http
  names      names such as ../../evil.ics, and events on other computers
  old        has forgotten every sync-token
  pieces     tells the changes in pieces of three
  busy       says 503 to every second PUT
  full       says 507 to every PUT
  wrong      knows nobody
  page       says 200 and sends a page to log in, whatever is asked
  stale      a word for Digest is good for one question
"""
import base64, hashlib, http.server, os, re, socketserver, ssl, subprocess, sys, threading, time, urllib.parse
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

folder, words = sys.argv[1], sys.argv[2:]
PASSWORD = words[words.index("--password") + 1] if "--password" in words else 'engine pass"\\wörd'
WITHOUT = words[words.index("--without") + 1].split(",") if "--without" in words else []
MOOD = words[words.index("--mood") + 1] if "--mood" in words else ""
LOCK = threading.RLock()
NS = {"D": "DAV:", "C": "urn:ietf:params:xml:ns:caldav", "A": "urn:ietf:params:xml:ns:carddav", "S": "http://calendarserver.org/ns/", "I": "http://apple.com/ns/ical/"}
SPACES = " ".join(f'xmlns:{k}="{v}"' for k, v in NS.items())
SHORT = {v: k for k, v in NS.items()}


class Collection:
    def __init__(self, kind, name, color="", sorts=("VEVENT", "VTODO")):
        self.kind, self.name, self.color, self.sorts = kind, name, color, sorts
        self.items, self.history, self.made = {}, [], 0

    def put(self, name, data):
        self.items[name] = (data, '"%s"' % hashlib.sha256(data + str(len(self.history)).encode()).hexdigest()[:16])
        self.history.append(name)

    def remove(self, name):
        del self.items[name]
        self.history.append(name)

    def token(self, n=None):
        return f"http://test/sync/{id(self)}/{len(self.history) if n is None else n}"


ALL = {}
COUNT = {"put": 0}
NONCES = {}


def short(tag):
    space, _, name = tag[1:].partition("}")
    return f"{SHORT.get(space, '?')}:{name}"


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def say(self, status, body=b"", kind="application/xml; charset=utf-8", **headers):
        self.send_response(status)
        self.send_header("Content-Type", kind)
        for k, v in headers.items():
            self.send_header(k.replace("_", "-"), v)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def allowed(self):
        said = self.headers.get("Authorization", "")
        how = "Basic" if "digest" in WITHOUT else "Digest"
        old = False
        if MOOD != "wrong" and said.startswith(how):
            if how == "Basic":
                if base64.b64decode(said[6:]).decode() == "ada:" + PASSWORD:
                    return True
            else:
                d = {k: a or b for k, a, b in re.findall(r'(\w+)=(?:"((?:[^"\\]|\\.)*)"|([^\s,]+))', said)}
                h = lambda s: hashlib.sha256(s.encode()).hexdigest()
                want = h(f'{h("ada:Test:" + PASSWORD)}:{d.get("nonce")}:{d.get("nc")}:{d.get("cnonce")}:auth:{h(self.command + ":" + self.path)}')
                n = d.get("nonce")
                if n in NONCES and d.get("response") == want and d.get("uri") == self.path:
                    count = int(d["nc"], 16)
                    old = MOOD == "stale" and NONCES[n] >= 1
                    if not old and count > NONCES[n]:
                        NONCES[n] = count
                        return True
        nonce = os.urandom(8).hex()
        NONCES[nonce] = 0
        self.say(401, b"", WWW_Authenticate='Basic realm="Test", charset="UTF-8"' if how == "Basic" else f'Digest realm="Test", qop="auth", algorithm=SHA-256, nonce="{nonce}"' + (", stale=true" if old else ""))
        return False

    def body(self):
        return self.rfile.read(int(self.headers.get("Content-Length", 0)))

    # /ada/NAME/ITEM
    def where(self):
        parts = [urllib.parse.unquote(p) for p in self.path.split("?")[0].split("/") if p]
        return parts

    def moody(self):
        said = self.headers.get("Authorization", "")
        with open(os.path.join(folder, "log"), "a") as f:
            f.write(f"{self.command} {self.path} {self.headers.get('Host')} {said.split(' ')[0] or '-'}\n")
        failure = self.failure(self.command, self.path)
        if failure:
            self.say(failure)
        elif MOOD == "garbage":
            self.say(207, b"<<<this is & no xml \xff\xfe")
        elif MOOD == "entities":
            self.say(207, b'<?xml version="1.0"?><!DOCTYPE a [<!ENTITY a "aaaaaaaaaa">' + b"".join(b'<!ENTITY %c "%s">' % (98 + i, b"&%c;" % (97 + i) * 10) for i in range(9)) + b']><multistatus xmlns="DAV:"><response><href>&j;</href></response></multistatus>')
        elif MOOD == "deep":
            self.say(207, b"<a>" * 1000000)
        elif MOOD == "huge":
            self.send_response(207)
            self.end_headers()
            self.close_connection = True
            try:
                while True:
                    self.wfile.write(b"<a>" + b"x" * 1000000 + b"</a>")
            except OSError:
                pass
        elif MOOD == "cut":
            self.send_response(207)
            self.send_header("Content-Length", "5000")
            self.end_headers()
            self.wfile.write(b'<?xml version="1.0"?><multistatus xmlns="DAV:"><respo')
            self.close_connection = True
        elif MOOD == "silent":
            time.sleep(30)
        elif MOOD == "circle":
            self.say(301, Location=self.path + "x/")
        elif MOOD == "away":
            if self.headers.get("Host", "").startswith("evil"):
                self.say(401, WWW_Authenticate='Basic realm="Test"')
            else:
                self.say(301, Location=f"{'https' if '--tls' in words else 'http'}://evil.example:{self.server.server_port}/ada/")
        elif MOOD == "open":
            self.say(301, Location=f"http://localhost:{self.server.server_port}/ada/")
        elif MOOD == "page":
            self.say(200, b"<!DOCTYPE html><html><body>Please log in</body></html>", "text/html")
        else:
            return False
        return True

    def kept(self, name):
        name = os.path.join(folder, name)
        return open(name).read().strip() if os.path.exists(name) else ""

    def failure(self, method, path):
        try:
            with open(os.path.join(folder, "fail")) as f:
                for line in f:
                    kind, part, status = line.split()
                    if kind == method and part in path:
                        return int(status)
        except FileNotFoundError:
            pass
        return 0

    def props(self, wanted, path):
        """The properties of what is at this path, by their short names, or None."""
        have = {"D:current-user-principal": "<D:href>/ada/</D:href>"}
        col = ALL.get(path[1]) if len(path) > 1 else None
        if path == ["ada"]:
            if "outbox" not in WITHOUT:
                have.update({"C:schedule-outbox-URL": f"<D:href>{self.kept('outbox') or '/ada/outbox/'}</D:href>", "C:calendar-user-address-set": "<D:href>/ada/</D:href><D:href>mailto:Ada@example.org</D:href>"})
            have.update({"D:resourcetype": "<D:collection/><D:principal/>", "C:calendar-home-set": "<D:href>/ada/</D:href>", "A:addressbook-home-set": "<D:href>/ada/</D:href>"})
        elif len(path) == 2 and col:
            calendar = col.kind == "calendar"
            have.update({
                "D:resourcetype": "<D:collection/>" + ("<C:calendar/>" if calendar else "<A:addressbook/>"),
                "D:displayname": escape(col.name),
                "D:supported-report-set": "" if "sync" in WITHOUT else "<D:supported-report><D:report><D:sync-collection/></D:report></D:supported-report>",
                "D:current-user-privilege-set": "<D:privilege><D:read/></D:privilege>" + ("" if path[1] == "readonly" else "<D:privilege><D:write/></D:privilege>"),
            })
            if "mark" not in WITHOUT:
                have["S:getctag"] = str(len(col.history))
                if "sync" not in WITHOUT:
                    have["D:sync-token"] = col.token()
            if calendar:
                have["C:supported-calendar-component-set"] = "".join(f'<C:comp name="{s}"/>' for s in col.sorts)
                if col.color:
                    have["I:calendar-color"] = col.color + "ff"
        elif len(path) == 3 and col and path[2] in col.items:
            have.update({"D:resourcetype": "", "D:getetag": escape(col.items[path[2]][1])})
        elif path:
            return None
        return self.found(have, wanted)

    def found(self, have, wanted):
        good = "".join(f"<{n}>{have[n]}</{n}>" for n in wanted if n in have)
        bad = "".join(f"<{n}/>" for n in wanted if n not in have and n[0] != "?")
        return (f"<D:propstat><D:prop>{good}</D:prop><D:status>HTTP/1.1 200 OK</D:status></D:propstat>" if good else "") + (
            f"<D:propstat><D:prop>{bad}</D:prop><D:status>HTTP/1.1 404 Not Found</D:status></D:propstat>" if bad else "")

    def several(self, answers, more=""):
        text = "".join(f"<D:response><D:href>{escape(h)}</D:href>{x}</D:response>" for h, x in answers)
        self.say(207, f'<?xml version="1.0" encoding="utf-8"?>\n<D:multistatus {SPACES}>{text}{more}</D:multistatus>'.encode())

    def do_PROPFIND(self):
        asked = self.body()
        if self.moody() or not self.allowed():
            return
        with LOCK:
            path = self.where()
            wanted = [short(e.tag) for e in ET.fromstring(asked)[0]]
            mine = self.props(wanted, path)
            if path and path[0] == ".well-known":
                return self.say(301, Location="/ada/")
            if mine is None:
                return self.say(404)
            out = [(self.path, mine)]
            if self.headers.get("Depth") == "1":
                base = "/" + "/".join(map(urllib.parse.quote, path)) + "/"
                kids = list(ALL) if len(path) == 1 else list(ALL[path[1]].items) if len(path) == 2 else []
                out += [(base + urllib.parse.quote(k) + ("/" if len(path) == 1 else ""), self.props(wanted, path + [k])) for k in kids]
            self.several(out + self.evil())

    def evil(self):
        if MOOD != "names" or len(self.where()) != 2:
            return []
        tag = '<D:propstat><D:prop><D:getetag>"1"</D:getetag></D:prop><D:status>HTTP/1.1 200 OK</D:status></D:propstat>'
        return [(h, tag) for h in ["../../evil.ics", "/ada/cal/..%2F..%2Fevil.ics", "/ada/cal/.server", "/ada/cal/about.toml", "/ada/cal/%00.ics", "http://evil.example/x.ics", "file:///etc/passwd", "/ada/cal/a%0d%0ab.ics", "", "http://[", "/ada/cal/" + "x" * 5000 + ".ics"]]

    def do_REPORT(self):
        asked = self.body()
        if self.moody() or not self.allowed():
            return
        with LOCK:
            path = self.where()
            col = ALL.get(path[1]) if len(path) == 2 else None
            if not col:
                return self.say(404)
            top = ET.fromstring(asked)
            wanted = [short(e.tag) for e in top.find("{DAV:}prop")]
            base = "/ada/" + urllib.parse.quote(path[1]) + "/"
            if short(top.tag) == "D:sync-collection":
                if "sync" in WITHOUT:
                    return self.say(403)
                token = top.findtext("{DAV:}sync-token") or ""
                start = 0
                if token:
                    if MOOD == "old" or not token.startswith(f"http://test/sync/{id(col)}/"):
                        return self.say(403, b'<?xml version="1.0"?><error xmlns="DAV:"><valid-sync-token/></error>')
                    start = int(token.rsplit("/", 1)[1])
                end = len(col.history) if MOOD != "pieces" else min(len(col.history), start + 3)
                names, more = list(dict.fromkeys(col.history[start:end])), ""
                if end < len(col.history):
                    more = f"<D:response><D:href>{base}</D:href><D:status>HTTP/1.1 507 Insufficient Storage</D:status></D:response>"
                out = []
                for n in names:
                    if n in col.items:
                        out.append((base + urllib.parse.quote(n), self.props(wanted, path + [n])))
                    elif token:
                        out.append((base + urllib.parse.quote(n), "<D:status>HTTP/1.1 404 Not Found</D:status>"))
                return self.several(out + self.evil(), more + f"<D:sync-token>{col.token(end)}</D:sync-token>")
            if "multiget" in WITHOUT:
                return self.say(501)
            out = []
            for h in top.findall("{DAV:}href"):
                name = urllib.parse.unquote(h.text).rsplit("/", 1)[1]
                if name not in col.items:
                    out.append((h.text, "<D:status>HTTP/1.1 404 Not Found</D:status>"))
                    continue
                data, etag = col.items[name]
                if self.failure("GET", h.text):
                    out.append((h.text, f"<D:status>HTTP/1.1 {self.failure('GET', h.text)} No</D:status>"))
                    continue
                out.append((h.text, self.found({"D:getetag": escape(etag), "C:calendar-data": escape(data.decode()), "A:address-data": escape(data.decode())}, wanted)))
            self.several(out)

    def item(self):
        path = self.where()
        col = ALL.get(path[1]) if len(path) > 1 else None
        return col, path[2] if len(path) > 2 else None

    def do_GET(self):
        self.body()
        if self.moody() or not self.allowed():
            return
        with LOCK:
            col, name = self.item()
            if not col or name not in col.items:
                return self.say(404)
            data, etag = col.items[name]
            if self.headers.get("If-None-Match") == etag:
                return self.say(304)
            self.say(200, data, "text/calendar", ETag=etag)

    def fits(self, col, name):
        have = col.items[name][1] if name in col.items else None
        match, none = self.headers.get("If-Match"), self.headers.get("If-None-Match")
        return not (match and match != have or none == "*" and have)

    def do_PUT(self):
        data = self.body()
        if self.moody() or not self.allowed():
            return
        with LOCK:
            col, name = self.item()
            COUNT["put"] += 1
            if MOOD == "full" or MOOD == "busy" and COUNT["put"] % 2:
                return self.say(507 if MOOD == "full" else 503)
            if not col or name is None or not data.startswith(b"BEGIN:VC"):
                return self.say(409)
            if self.where()[1] == "readonly":
                return self.say(403)
            # an event in a list of tasks, or a task in a calendar for events alone (RFC 4791, 5.3.2.1)
            if col.kind == "calendar" and not any(b"BEGIN:" + s.encode() in data for s in col.sorts):
                return self.say(403)
            if not self.fits(col, name):
                return self.say(412)
            new = name not in col.items
            if "etag" in WITHOUT:
                data = data.replace(b"END:VCALENDAR", b"X-SERVER:was here\r\nEND:VCALENDAR") if b"X-SERVER" not in data else data
            col.put(name, data)
            if "etag" in WITHOUT:
                return self.say(201 if new else 204)
            self.say(201 if new else 204, ETag=col.items[name][1])

    def do_POST(self):
        asked = self.body().decode().replace("\r\n ", "")
        if self.moody() or not self.allowed():
            return
        if self.where() != ["ada", "outbox"] or "outbox" in WITHOUT:
            return self.say(404)
        if self.kept("lead"):
            return self.say(307, Location=self.kept("lead"))
        if "\r\nORGANIZER:mailto:ada@example.org\r\n" not in asked or "\r\nMETHOD:REQUEST\r\n" not in asked or not self.headers.get("Content-Type", "").startswith("text/calendar"):
            return self.say(403)
        with open(os.path.join(folder, "asked"), "a") as f:
            f.write(asked)
        known = {}
        if os.path.exists(os.path.join(folder, "busy")):
            for line in open(os.path.join(folder, "busy")):
                who, kind, *times = line.split()
                known.setdefault(who, []).extend(f"FREEBUSY;FBTYPE={kind}:{t}" for t in times)
        out = ""
        for who in re.findall(r"\r\nATTENDEE[^:\r]*:(?i:mailto:)([^\r]+)", asked):
            text = "\r\n".join(["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:x", "METHOD:REPLY", "BEGIN:VFREEBUSY", "UID:x", "ATTENDEE:mailto:" + who, *known.get(who, []), "END:VFREEBUSY", "END:VCALENDAR", ""])
            out += f"<C:response><C:recipient><D:href>mailto:{escape(who)}</D:href></C:recipient><C:request-status>{'2.0;Success' if who in known else '3.7;Could not find principal'}</C:request-status>{'<C:calendar-data>' + escape(text) + '</C:calendar-data>' if who in known else ''}</C:response>"
        self.say(200, f'<?xml version="1.0"?><C:schedule-response {SPACES}>{out}</C:schedule-response>'.encode())

    def do_DELETE(self):
        self.body()
        if self.moody() or not self.allowed():
            return
        with LOCK:
            col, name = self.item()
            if not col or name is not None and name not in col.items:
                return self.say(404)
            if name is None:
                del ALL[self.where()[1]]
            elif not self.fits(col, name):
                return self.say(412)
            else:
                col.remove(name)
            self.say(204)

    def do_MKCOL(self):
        asked = self.body()
        if self.moody() or not self.allowed():
            return
        text = asked.decode()
        name = ET.fromstring(asked).findtext(".//{DAV:}displayname")
        color = ET.fromstring(asked).findtext(".//{http://apple.com/ns/ical/}calendar-color") or ""
        with LOCK:
            ALL[self.where()[1]] = Collection("calendar" if "C:calendar/" in text else "addressbook", name, color)
        self.say(201)

    def do_PROPPATCH(self):
        self.body()
        if self.allowed():
            self.several([])


class Server(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True

    def handle_error(self, *a):
        pass


os.makedirs(folder, exist_ok=True)
with open(os.path.join(folder, "pw"), "w") as f:
    f.write(PASSWORD)
event = b"BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:x\r\nBEGIN:VEVENT\r\nUID:one\r\nDTSTAMP:20270101T000000Z\r\nDTSTART:20270101T100000Z\r\nSUMMARY:One\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
ALL["cal"] = Collection("calendar", "Work", "#3584e4", ("VEVENT",))
ALL["cal"].put("one.ics", event)
ALL["cal"].put("two with blank.ics", event.replace(b"one", b"two").replace(b"One", b"Two"))
ALL["readonly"] = Collection("calendar", "Holidays")
ALL["readonly"].put("one.ics", event)
ALL["todo"] = Collection("calendar", "To do", "", ("VTODO",))
ALL["todo"].put("milk.ics", b"BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:x\r\nBEGIN:VTODO\r\nUID:milk\r\nDTSTAMP:20270101T000000Z\r\nSUMMARY:Milk\r\nEND:VTODO\r\nEND:VCALENDAR\r\n")
ALL["notes"] = Collection("calendar", "Notes", "", ("VJOURNAL",))
ALL["people"] = Collection("addressbook", "People")
server = Server(("127.0.0.1", 0), Handler)
if "--tls" in words:
    key, cert = os.path.join(folder, "key.pem"), os.path.join(folder, "cert.pem")
    subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", key, "-out", cert, "-days", "30", "-subj", "/CN=localhost", "-addext", "subjectAltName=DNS:localhost,DNS:evil.example"], check=True, capture_output=True)
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert, key)
    server.socket = context.wrap_socket(server.socket, server_side=True)
    with open(os.path.join(folder, "sum"), "w") as f:
        f.write(":".join(f"{b:02x}" for b in hashlib.sha256(ssl.PEM_cert_to_DER_cert(open(cert).read())).digest()))
threading.Thread(target=server.serve_forever, daemon=True).start()
with open(os.path.join(folder, "port.new"), "w") as f:
    f.write(str(server.server_port))
os.rename(os.path.join(folder, "port.new"), os.path.join(folder, "port"))
if "--stay" in words:
    while os.path.isdir(folder):
        time.sleep(1)
else:
    sys.stdin.read()
