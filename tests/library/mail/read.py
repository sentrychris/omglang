#!/usr/bin/env python3
"""Makes up mails with Python's own library and asks std/mail what is in them.

    python3 -I tests/library/mail/read.py POST [HOW MANY [FIRST SEED]]

POST is tests/library/mail/post.omg, built. Python's email package wrote the mails, so it knows
what is in them. What differs is printed; the exit code is 1 then.
"""
import datetime, email.header, email.message, email.mime.application, email.mime.image, email.mime.message
import email.mime.multipart, email.mime.text, email.policy, email.utils, hashlib, json, os, random, subprocess, sys, tempfile
from email import charset as cs

WORDS = ["hello", "Grüße", "naïve", "Привет", "мир", "日本語", "のテスト", "한국어", "中文字符", "שלום", "مرحبا", "ação", "ﬁn", "=", "?", "=?", "a_b",
         "\"quoted\"", "(x)", "<y>", "a,b", "c;d", "100%", "e@f", ".", "..", "From", "--", "😀", "\\"]
SETS = {"utf-8": None, "iso-8859-1": "Grüße naïve ação hello x", "iso-8859-15": "10 € Grüße", "windows-1251": "Привет мир hello", "koi8-r": "Привет мир",
        "iso-2022-jp": "日本語 のテスト hello", "shift_jis": "日本語 のテスト", "euc-jp": "日本語 のテスト", "euc-kr": "한국어 hello", "gb2312": "中文字符",
        "gb18030": "中文字符 😀", "big5": "中文字符", "windows-1255": "שלום", "windows-1256": "مرحبا", "us-ascii": "hello world = ? x"}


def phrase(r, n=6):
    return " ".join(r.choice(WORDS) for _ in range(r.randint(1, n)))


def body(r, words=WORDS):
    lines = []
    for _ in range(r.randint(0, 12)):
        lines.append(" ".join(r.choice(words) for _ in range(r.randint(0, 25))) + r.choice(["", "", " ", "\t"]))
    return "\n".join(lines)


def text_part(r, kind):
    name = r.choice(list(SETS))
    t = body(r) if name == "utf-8" else body(r, SETS[name].split())
    c = cs.Charset(name)
    c.body_encoding = r.choice([cs.QP, cs.BASE64]) if name not in ("iso-2022-jp", "us-ascii") else r.choice([cs.QP, cs.BASE64, None])
    c.input_charset = c.output_charset = name
    c.input_codec = c.output_codec = name
    p = email.message.Message()
    p["Content-Type"] = "text/" + kind
    raw = t.encode(name)
    p.set_param("charset", name)
    if c.body_encoding == cs.QP:
        import quopri
        p["Content-Transfer-Encoding"] = r.choice(["quoted-printable", "Quoted-Printable"])
        p.set_payload(quopri.encodestring(raw, quotetabs=r.random() < .5).decode("ascii"))
    elif c.body_encoding == cs.BASE64:
        import base64
        p["Content-Transfer-Encoding"] = "base64"
        p.set_payload(base64.encodebytes(raw).decode("ascii"))
    else:
        p["Content-Transfer-Encoding"] = "7bit"
        p.set_payload(raw.decode("ascii"))
    if r.random() < .15:
        p.add_header("Content-Disposition", "attachment", filename=file_name(r))
    return p


def file_name(r):
    n = r.choice(["report", "Grüße aus Köln", "日本語の文書", "a b c", "x\"y", "it's", "100%", "a;b", "very long name " * 8]).strip()
    n += r.choice([".pdf", ".txt", ".tar.gz", ""])
    return n if n.isascii() else ("utf-8", r.choice(["", "de"]), n)


def file_part(r):
    data = r.randbytes(r.choice([0, 1, 2, 3, 57, 1000, 5000]))
    p = email.mime.application.MIMEApplication(data, r.choice(["pdf", "octet-stream", "zip"]))
    if r.random() < .8:
        p.add_header("Content-Disposition", r.choice(["attachment", "inline"]), filename=file_name(r))
    if r.random() < .3:
        p.add_header("Content-ID", f"<{r.randint(1, 99999)}@here>")
    return p


def part(r, deep):
    k = r.random()
    if deep > 4 or k < .35:
        return text_part(r, r.choice(["plain", "html", "plain"]))
    if k < .55:
        return file_part(r)
    if k < .62:
        return email.mime.message.MIMEMessage(whole(r, deep + 2))
    m = email.mime.multipart.MIMEMultipart(r.choice(["mixed", "alternative", "related", "report", "x-odd"]))
    if r.random() < .3:
        m.preamble = "This is not shown.\n"
    if r.random() < .3:
        m.epilogue = "\nNor is this.\n"
    for _ in range(r.randint(1, 4)):
        m.attach(part(r, deep + 1))
    return m


def people(r):
    return [(phrase(r, 3) if r.random() < .8 else "", r.choice(["ada", "bob.b", "x+y", "o'brien"]) + "@" + r.choice(["example.org", "mail.example.com"])) for _ in range(r.randint(1, 4))]


def whole(r, deep=0):
    m = part(r, deep)
    names = [w for w in SETS if w != "us-ascii"]
    subject = phrase(r, 12)
    m["Subject"] = email.header.Header(subject, "utf-8") if r.random() < .7 else subject if subject.isascii() else email.header.Header(subject, "utf-8")
    for field in ["From", "To", "Cc"]:
        m[field] = ", ".join(email.utils.formataddr(p) for p in people(r))
    zone = datetime.timezone(datetime.timedelta(minutes=r.randint(-47, 56) * 15))
    m["Date"] = email.utils.format_datetime(datetime.datetime(r.randint(1971, 2099), r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59), r.randint(0, 59), tzinfo=zone))
    m["Message-ID"] = email.utils.make_msgid(domain="example.org")
    if r.random() < .5:
        m["References"] = " ".join(email.utils.make_msgid(domain="example.org") for _ in range(r.randint(1, 5)))
    return m


def leaf(p, place):
    if p.get_content_type() == "message/rfc822":
        return {"kind": "message/rfc822", "place": place, "inside": tree(p.get_payload(0))}
    data = p.get_payload(decode=True)
    out = {"kind": p.get_content_type(), "place": place, "size": len(data), "sum": hashlib.sha256(data).hexdigest()[:16]}
    name = p.get_filename()
    if name:
        name = email.utils.collapse_rfc2231_value(name)
        name = name.replace("\r", "").replace("\n", "").strip()
        out["name"] = name
    if p["Content-ID"]:
        out["id"] = p["Content-ID"].strip("<>")
    if p.get_content_maintype() == "text":
        out["text"] = data.decode(p.get_param("charset")).replace("\r\n", "\n")
    return out


def tree(p, place=""):
    if p.is_multipart() and p.get_content_maintype() == "multipart":
        return {"kind": p.get_content_type(), "place": place, "parts": [tree(x, (place + "." if place else "") + str(i + 1)) for i, x in enumerate(p.get_payload())]}
    return leaf(p, place or "1")


def words(t):
    return " ".join(str(email.header.make_header(email.header.decode_header(t))).split())


def known(m, crlf):
    q = email.message_from_bytes(m, policy=email.policy.compat32)
    pairs = lambda f: [[" ".join(words(n).split()), a] for n, a in email.utils.getaddresses([str(q[f])])]
    return {"subject": words(str(q["Subject"])), "from": pairs("From")[:1], "to": pairs("To"), "cc": pairs("Cc"),
            "date": int(email.utils.parsedate_to_datetime(q["Date"]).timestamp() * 1000), "id": q["Message-ID"].strip("<>"),
            "refs": [w.strip("<>") for w in (q["References"] or "").split()], "tree": tree(q)}


def main():
    show, many, first = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 300, int(sys.argv[3]) if len(sys.argv) > 3 else 1
    bad = 0
    with tempfile.TemporaryDirectory() as d:
        files, want = [], []
        for seed in range(first, first + many):
            r = random.Random(seed)
            m = whole(r).as_bytes()
            crlf = r.random() < .5
            if crlf:
                m = m.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
            path = os.path.join(d, f"{seed}.eml")
            open(path, "wb").write(m)
            files.append(path)
            want.append(known(m, crlf))
        got = []
        for i in range(0, many, 200):
            done = subprocess.run([show, "show", *files[i:i + 200]], capture_output=True, text=True, encoding="utf-8")
            if done.returncode:
                print(done.stderr[-1500:])
            got += done.stdout.splitlines()
        for path, w, g in zip(files, want, got):
            g = json.loads(g)
            g["subject"] = " ".join(g["subject"].split())
            for key in w:
                if w[key] != g[key]:
                    bad += 1
                    if bad <= 5:
                        print(os.path.basename(path), key, "\n  python:", json.dumps(w[key], ensure_ascii=False)[:1500], "\n  ours:  ", json.dumps(g[key], ensure_ascii=False)[:1500])
        if len(got) != many:
            print(f"{many} mails, {len(got)} answers")
            bad += 1
    print(f"{many} mails, {bad} differences")
    sys.exit(1 if bad else 0)


main()
