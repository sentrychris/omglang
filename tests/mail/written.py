#!/usr/bin/env python3
"""Lets tools/mail write made-up mails and reads them with Python's own library.

    python3 -I tests/mail/written.py WRITE [HOW MANY [FIRST SEED]]

WRITE is tests/mail/write.omg, built. What differs is printed; the exit code is 1 then.
"""
import datetime, email, email.header, email.policy, email.utils, json, os, random, re, subprocess, sys, tempfile

WORDS = ["hello", "Grüße", "Привет", "日本語", "שלום", "مرحبا", "=?utf-8?q?x?=", "=?", "=20", "a_b", "\"quoted\"", "(x)", "<y>", "a,b", "c;d", "100%",
         "e@f", ".", "..", "From ", "From", "--", "-- ", ">", "😀", "👩🏽‍🚀", "é", "\\", "\t", "  ", "x" * 80, "y" * 300, "?=", ":", "Bcc: evil@example.org"]
KINDS = ["application/pdf", "image/png", "text/plain", "Text/HTML", "", "nonsense", "a/b/c", "multipart/mixed", "message/rfc822", "x/y; z=1", "x/y\r\nBcc: evil@example.org"]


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
         "moment": r.randint(0, 4 * 10**9) * 1000, "zone": r.choice(["UTC", "Europe/Berlin", "America/New_York", "Asia/Kolkata"])}
    for f, most in (("to", 30), ("cc", 3), ("bcc", 3), ("reply_to", 1)):
        if r.random() < .6:
            m[f] = [person(r) for _ in range(r.randint(0, most))]
    if r.random() < .5:
        m["answers"] = "last@example.org"
        m["references"] = [f"{x}{'z' * r.choice([3, 100])}@example.org" for x in range(r.randint(0, 40))]
    if r.random() < .5:
        m["files"] = [{"name": r.choice(["report.pdf", "Grüße aus Köln.txt", "日本語の文書" * 8 + ".odt", "a\"b\\c", "x\r\ny", "long name " * 30, "", "100%'s.txt"]),
                       "kind": r.choice(KINDS), "data": list(r.randbytes(r.choice([0, 1, 2, 3, 56, 57, 58, 114, 1000])))} for _ in range(r.randint(1, 4))]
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
        if f == "to" and not want and not m.get("cc") and not m["keep"]:
            same("To", "undisclosed-recipients:;", p.get("To"))
            continue
        # a coded name holds its blanks, a simple one is what is between them
        same(h, want, got)
    same("from", [(one_line(m["from"]["name"]), host(m["from"]["address"]))], people(p, "From"))
    same("date", m["moment"] // 1000, int(email.utils.parsedate_to_datetime(p["Date"]).timestamp()))
    if not re.fullmatch(r"<[a-z2-7]{26}@[^@<> ]+>", p["Message-ID"].strip()): wrong.append(f"id: {p['Message-ID']}")
    if "answers" in m:
        refs = [f"<{x}>" for x in m["references"] + [m["answers"]]]
        same("references", refs if len(refs) <= 20 else refs[:1] + refs[-19:], p["References"].split())
        same("in reply to", "<last@example.org>", p["In-Reply-To"].strip())
    parts = p.get_payload() if p.is_multipart() else [p]
    text = m["text"].replace("\r\n", "\n").replace("\r", "\n")
    if text and text[-1] != "\n": text += "\n"
    data = parts[0].get_payload(decode=True)
    if parts[0].get("Content-Transfer-Encoding") == "quoted-printable" and re.search(rb"\r\n(From |\.)", raw.split(b"\r\n\r\n", 1)[1]) and not p.is_multipart(): wrong.append("a line begins with From or a dot")
    got = data.decode("utf-8").replace("\r\n", "\n")
    same("text", text, got)
    same("files", len(m.get("files", [])), len(parts) - 1)
    for want, got in zip(m.get("files", []), parts[1:]):
        same("a file", bytes(want["data"]), got.get_payload(decode=True))
        name = got.get_filename()
        same("its name", one_line(want["name"]), email.utils.collapse_rfc2231_value(name).replace("\r\n", "") if name else "")
        kind = want["kind"].lower()
        if not re.fullmatch(r"[a-z]+/[a-z]+", kind) or kind == "multipart/mixed": kind = "application/octet-stream"
        same("its kind", kind, got.get_content_type())
    return wrong


def main():
    write, many, seed = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 300, int(sys.argv[3]) if len(sys.argv) > 3 else 1
    bad = 0
    with tempfile.TemporaryDirectory() as d:
        mails = [made(random.Random(seed + i)) for i in range(many)]
        with open(d + "/list", "w") as f:
            f.writelines(json.dumps(m) + "\n" for m in mails)
        done = subprocess.run([write, d + "/list", d], capture_output=True, text=True)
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
