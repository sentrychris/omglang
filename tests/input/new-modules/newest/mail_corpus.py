# corpus.py POST FILES...: what std/mail and Python's email say about mails of test collections
import sys, json, subprocess, email, email.policy, email.utils, email.header, hashlib, os
post, files = sys.argv[1], sys.argv[2:]
def words(t):
    try: return " ".join(str(email.header.make_header(email.header.decode_header(t))).split())
    except Exception as e: return " ".join(t.split())
def leaves(p, out):
    if p.is_multipart() and p.get_content_maintype() == "multipart":
        for x in p.get_payload(): leaves(x, out)
    elif p.get_content_type() == "message/rfc822": out.append(("message/rfc822", "", ""))
    else:
        d = p.get_payload(decode=True) or b""
        n = p.get_filename() or ""
        out.append((p.get_content_type(), " ".join(words(n).split()), hashlib.sha256(d.replace(b"\r\n", b"\n").rstrip(b"\n")).hexdigest()[:10]))
    return out
ok = bad = 0
for f in files:
    g = subprocess.run([post, f], capture_output=True)
    if g.returncode: print(f, "FAILS", g.stderr.decode()[-300:]); bad += 1; continue
    g = json.loads(g.stdout)
    raw = open(f, "rb").read()
    q = email.message_from_bytes(raw, policy=email.policy.compat32)
    try: pairs = lambda h: [[" ".join(words(n).split()), a] for n, a in email.utils.getaddresses([str(x) for x in q.get_all(h, [])]) if n or a]
    except Exception: pass
    diffs = []
    def d(k, a, b):
        if a != b: diffs.append(f"  {k}\n     python {a!r:.500}\n     ours   {b!r:.500}")
    d("subject", words(str(q["Subject"] or "")), " ".join(g["subject"].split()))
    for h in ("to", "cc"): d(h, pairs(h), g[h])
    d("from", pairs("from")[:1], g["from"])
    try: when = int(email.utils.parsedate_to_datetime(q["Date"]).timestamp() * 1000) if q["Date"] else None
    except Exception: when = None
    d("date", when, g["date"])
    d("parts", leaves(q, []), [tuple(x) for x in g["leaves"]])
    if diffs: bad += 1; print(os.path.basename(f)); print("\n".join(diffs))
    else: ok += 1
print(ok, "same", bad, "other")
