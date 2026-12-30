#!/usr/bin/env python3
"""Lets std/mail write made-up mails and reads them with Python's own library.

    python3 -I tests/library/mail/written.py POST [HOW MANY [FIRST SEED]]

POST is tests/library/mail/post.omg, built. What differs is printed; the exit code is 1 then.
"""
import datetime, email, email.header, email.policy, email.utils, json, os, random, re, subprocess, sys, tempfile

WORDS = ["hello", "Grüße", "Привет", "日本語", "שלום", "مرحبا", "=?utf-8?q?x?=", "=?", "=20", "a_b", "\"quoted\"", "(x)", "<y>", "a,b", "c;d", "100%",
         "e@f", ".", "..", "From ", "From", "--", "-- ", ">", "😀", "👩🏽‍🚀", "é", "\\", "\t", "  ", "x" * 80, "y" * 300, "?=", ":", "Bcc: evil@example.org"]
KINDS = ["application/pdf", "image/png", "text/plain", "Text/HTML", "", "message/rfc822", "x/y; z=1", "text/csv; charset=latin1; header=present"]


def phrase(r, n=8):
    return " ".join(r.choice(WORDS) for _ in range(r.randint(0, n)))


def text(r):
    ends = r.choice(["\n", "\n", "\r\n", "\r"])
    words = WORDS if r.random() < .7 else ["plain", "words", ".", "..", "From", "of", "ASCII", "-- "]
    t = ends.join(" ".join(r.choice(words) for _ in range(r.choice([0, 1, 5, 30]))) for _ in range(r.randint(0, 12)))
    return t if r.random() < .98 else t + "\0\x7f\x0b"


def person(r):
    name = r.choice(["", "Ada Lovelace", "Grüße, Köln", "O'Neil (x)", "\"Q\" \\ z", "日本語 太郎", "a.b", "x\r\nBcc: evil@example.org", "=?utf-8?q?evil?=", "  two  blanks  ",
                     "A very long name that goes on " * 5, "Ünicode " * 20])
    who = r.choice(["ada", "a.b+c", "x_y", "!#$%&'*/=?^`{|}~", "A.B"])
    return {"name": name, "address": who + "@" + r.choice(["example.org", "EXAMPLE.org", "a-b.example.com", "bücher.example", "例え.テスト"])}


def made(r):
    m = {"from": person(r), "subject": phrase(r) + r.choice(["", "", "\r\nBcc: evil@example.org", " word" * 200]), "text": text(r),
         "date": r.randint(0, 4 * 10**9) * 1000}
    for f, most in (("to", 30), ("cc", 3), ("bcc", 3), ("reply_to", 1)):
        if r.random() < .6:
            m[f] = [person(r) for _ in range(r.randint(0, most))]
    if r.random() < .5:
        m["answers"] = "last@example.org"
        m["references"] = [f"{x}{'z' * r.choice([3, 100])}@example.org" for x in range(r.randint(0, 40))]
    if r.random() < .5:
        m["files"] = [{"name": r.choice(["report.pdf", "Grüße aus Köln.txt", "日本語の文書" * 8 + ".odt", "a\"b\\c", "x\r\ny", "long name " * 30, "", "100%'s.txt"]),
                       "kind": r.choice(KINDS), "data": list(r.randbytes(r.choice([0, 1, 2, 3, 56, 57, 58, 114, 1000])))} for _ in range(r.randint(1, 4))]
    if r.random() < .5:
        m["html"] = "<p>" + text(r)
        if r.random() < .3: del m["text"]
        for i in range(r.randint(0, 3)):
            m["html"] += f"<img src=\"cid:pic{i}@here\">"
            m.setdefault("files", []).insert(0, {"name": r.choice(["", "a.png", "ä.png"]), "kind": "image/png", "data": list(r.randbytes(30)), "id": r.choice([f"pic{i}@here", f"<pic{i}@here>"])})
        if r.random() < .3: m.setdefault("files", []).append({"name": "b.png", "data": [1, 2], "id": "not-in-html"})
    if r.random() < .2: m.setdefault("files", []).append({"name": r.choice(["", "invite.ics"]), "kind": "text/calendar; method=REQUEST", "data": list("BEGIN:VCALENDAR\r\nSUMMARY:Grüße\r\n".encode())})
    if r.random() < .3:
        m["headers"] = {"X-Words": phrase(r), "List-Unsubscribe": "<https://example.org/" + "u" * r.choice([5, 200]) + ">, <mailto:x@example.org>", "Auto-Submitted": "auto-generated"}
        if r.random() < .5: m["headers"] = [[k, v] for k, v in m["headers"].items()] + [["X-Words", "again"]]
    if r.random() < .3:
        # a person as one text
        a = m["from"]
        n = one_line(a["name"])
        if n: m["from"] = r.choice([n if not n.startswith('"') else '"' + n.replace("\\", "\\\\").replace('"', '\\"') + '"', '"' + n.replace("\\", "\\\\").replace('"', '\\"') + '"']) + " <" + a["address"] + ">"
        else: m["from"] = a["address"]
        m["_from"] = {"name": n, "address": a["address"]}
    m["keep"] = r.random() < .3
    return m


def words(value):
    """A header as people see it. Python joins its lines with their blanks."""
    return "".join(b.decode(c or "ascii") if isinstance(b, bytes) else b for b, c in email.header.decode_header(re.sub(r"\r\n(?=[ \t])", "", value)))


def one_line(t):
    return "".join(" " if ord(c) < 32 or ord(c) == 127 else c for c in t).strip(" ")


def people(m, field):
    got = [m.get(field)] if m.get(field) else []
    got = [re.sub(r"\r\n(?=[ \t])", "", x) for x in got]
    return [(words(n), a) for n, a in email.utils.getaddresses(got)]


def host(a):
    who, _, h = a.rpartition("@")
    return who + "@" + {"bücher.example": "xn--bcher-kva.example", "例え.テスト": "xn--r8jz45g.xn--zckzah"}.get(h, h.lower())


def check(m, raw):
    wrong = []
    def same(what, a, b):
        if a != b:
            at = 0
            if isinstance(a, str) and isinstance(b, str):
                at = max(0, len(os.path.commonprefix([a, b])) - 60)
                a, b = a[at:], b[at:]
            wrong.append(f"{what} ({at})\n    wanted {a!r:.600}\n    got    {b!r:.600}")
    head = raw.split(b"\r\n\r\n", 1)[0]
    if re.search(rb"(?<!\r)\n|\r(?!\n)", raw): wrong.append("a line end that is not CR LF")
    if max(raw, default=0) > 126: wrong.append("not ASCII")
    for l in raw.split(b"\r\n"):
        if len(l) > 998: wrong.append(f"a line of {len(l)}")
    for l in head.split(b"\r\n"):
        if len(l) > 78 and b" " in l.strip() and len(l.split(None, 1)[-1].split()) > 1: wrong.append(f"a header line of {len(l)}: {l[:100]!r}")
        if not l.strip(): wrong.append("an empty line in the header")
        if l.startswith(b"Bcc") and not m["keep"]: wrong.append("the hidden people are told")
        for w in re.findall(rb"=\?[^?]*\?B\?[^?]*\?=", l):
            if len(w) > 75: wrong.append("a coded word of more than 75")
    p = email.message_from_bytes(raw, policy=email.policy.compat32)
    if p.defects: wrong.append(f"defects: {p.defects}")
    same("subject", one_line(m["subject"]), words(p.get("Subject", "")))
    for f, h in (("to", "To"), ("cc", "Cc"), ("bcc", "Bcc"), ("reply_to", "Reply-To")):
        want = [(one_line(x["name"]), host(x["address"])) for x in m.get(f, [])]
        if f == "bcc" and not m["keep"]: want = []
        got = people(p, h)
        if f == "to" and not want and not m.get("cc") and not (m["keep"] and m.get("bcc")):
            same("To", "undisclosed-recipients:;", p.get("To"))
            continue
        # a coded name holds its blanks, a simple one is what is between them
        same(h, want, got)
    who = m.get("_from", m["from"])
    same("from", [(one_line(who["name"]), host(who["address"]))], people(p, "From"))
    same("date", m["date"] // 1000, int(email.utils.parsedate_to_datetime(p["Date"]).timestamp()))
    if not re.fullmatch(r"<[a-z2-7]{26}@[^@<> ]+>", p["Message-ID"].strip()): wrong.append(f"id: {p['Message-ID']}")
    if "answers" in m:
        refs = [f"<{x}>" for x in m["references"] + [m["answers"]]]
        same("references", refs if len(refs) <= 20 else refs[:1] + refs[-19:], p["References"].split())
        same("in reply to", "<last@example.org>", p["In-Reply-To"].strip())
    if "headers" in m:
        for k, v in m["headers"].items() if isinstance(m["headers"], dict) else m["headers"]:
            if one_line(v) not in [words(x).strip(" ") for x in p.get_all(k, [])]: wrong.append(f"header {k}: {v!r} {p.get_all(k)}")
    leaves = lambda x: [x] if x.get_content_maintype() != "multipart" else [y for z in x.get_payload() for y in leaves(z)]
    files, html = m.get("files", []), m.get("html")
    near = [f for f in files if "id" in f and html and "cid:" + f["id"].strip("<>") in html]
    dates = [f for f in files if f.get("kind", "").startswith("text/calendar")]
    rest = [f for f in files if f not in near and f not in dates]
    texts = [k for k in ("text", "html") if k in m]
    # the shape: what is not there leaves no box behind
    leaf = lambda k: "text/plain" if k == "text" else "text/html"
    shape = [leaf(k) if k == "text" or not near else ["multipart/related", "text/html"] + [f["kind"] for f in near] for k in texts] + ["text/calendar"] * len(dates)
    shape = ["multipart/alternative"] + shape if len(shape) > 1 else shape[0]
    got = lambda x: x.get_content_type() if x.get_content_maintype() != "multipart" else [x.get_content_type()] + [got(y) for y in x.get_payload()]
    shape_is = got(p)
    if rest and shape_is[0] == "multipart/mixed": shape_is = shape_is[1]
    same("the shape", str(shape), str(shape_is))
    all_parts = leaves(p)
    order = [("text", None)] * ("text" in m) + [("html", None)] * bool(html) + [("near", f) for f in near] + [("date", f) for f in dates] + [("file", f) for f in rest]
    same("how many parts", len(order), len(all_parts))
    for (what, want), got in zip(order, all_parts):
        if what in ("text", "html"):
            text = m[what].replace("\r\n", "\n").replace("\r", "\n")
            if text and text[-1] != "\n": text += "\n"
            if got.get("Content-Transfer-Encoding") == "quoted-printable" and re.search(rb"\r\n(From |\.)", raw.split(b"\r\n\r\n", 1)[1]) and not files: wrong.append("a line begins with From or a dot")
            same(what, text, got.get_payload(decode=True).decode("utf-8").replace("\r\n", "\n"))
            continue
        data = bytes(want["data"])
        kind = want.get("kind", "").lower().split(";")[0]
        ready = max(data, default=0) < 128 and 0 not in data and not re.search(rb"\r(?!\n)", data)
        if kind == "message/rfc822" and ready:
            # a mail in a mail is not packed
            if re.sub(rb"(?<!\r)\n", b"\r\n", data) not in raw: wrong.append("the mail in the mail is another one")
        else: same("a file", data, got.get_payload(decode=True))
        name = got.get_filename()
        same("its name", one_line(want["name"]), email.utils.collapse_rfc2231_value(name).replace("\r\n", "") if name else "")
        if kind == "message/rfc822" and not ready: kind = "application/octet-stream"
        if not kind: kind = {"report.pdf": "application/pdf", "Grüße aus Köln.txt": "text/plain", "100%'s.txt": "text/plain", "b.png": "image/png"}.get(want["name"], "application/vnd.oasis.opendocument.text" if want["name"].endswith(".odt") else "application/octet-stream")
        same("its kind", kind, got.get_content_type())
        same("its id", want.get("id", "").strip("<>"), (got["Content-ID"] or "").strip("<>"))
        same("its place", {"near": "inline", "date": None, "file": "attachment"}[what], got.get_content_disposition())
        if what == "date": same("the method", "REQUEST", got.get_param("method"))
    return wrong


def main():
    write, many, seed = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 300, int(sys.argv[3]) if len(sys.argv) > 3 else 1
    bad = 0
    with tempfile.TemporaryDirectory() as d:
        mails = [made(random.Random(seed + i)) for i in range(many)]
        with open(d + "/list", "w") as f:
            f.writelines(json.dumps({k: v for k, v in m.items() if k[0] != "_"}) + "\n" for m in mails)
        done = subprocess.run([write, "write", d + "/list", d], capture_output=True, text=True, encoding="utf-8")
        if done.returncode:
            print(done.stderr[-1500:])
        for i, m in enumerate(mails):
            raw = open(f"{d}/{i}.eml", "rb").read() if os.path.exists(f"{d}/{i}.eml") else b"error: nothing written"
            wrong = [raw.decode()] if raw.startswith(b"error: ") else check(m, raw)
            if wrong:
                bad += 1
                if bad <= 5: print(f"seed {seed + i}:", "\n  ".join(wrong)[:2000])
    print(f"{many} mails, {bad} not as they should be")
    return bad > 0


sys.exit(main())
