# links.py SITE REPO: every internal link and anchor, and every link into the omglang repository.
import sys, os, re, html

root, repo = sys.argv[1:3]
bad = 0
n = 0
pages = {}
for d, _, fs in os.walk(root):
    for f in fs:
        if f.endswith(".html"):
            pages[os.path.normpath(os.path.join(d, f))] = open(os.path.join(d, f)).read()
ids = {p: set(re.findall(r'\bid="([^"]+)"', s)) for p, s in pages.items()}
for p, s in pages.items():
    dup = [i for i in ids[p] if len(re.findall(r'\bid="%s"' % re.escape(i), s)) > 1]
    if dup:
        print("DUP", p, dup)
        bad += 1
    for u in set(re.findall(r'(?:href|src|poster|data-src|content)="([^"]+)"', s)):
        u = html.unescape(u)
        m = re.match(r"https://github.com/sentrychris/omglang/(?:blob|tree)/main/([^#?]*)", u)
        if m:
            n += 1
            if not os.path.exists(os.path.join(repo, m.group(1))):
                print("MISSING in repo", p, u)
                bad += 1
            continue
        if u.startswith("https://versyx.digital/omglang/"):
            u = "/omglang/" + u[len("https://versyx.digital/omglang/") :]
        if re.match(r"[a-z]+:|//", u):
            continue
        if " " in u or not re.search(r"[./#]", u) or re.fullmatch(r"#[0-9a-f]{6}", u):
            continue
        n += 1
        path, _, frag = u.partition("#")
        path = path.split("?")[0]
        if path.startswith("/omglang"):
            t = root + path[len("/omglang") :]
        elif path:
            t = os.path.join(os.path.dirname(p), path)
        else:
            t = p
        t = os.path.normpath(t)
        if os.path.isdir(t):
            t = os.path.join(t, "index.html")
        if not os.path.exists(t):
            print("MISSING", p, u)
            bad += 1
        elif frag and t in ids and frag not in ids[t] and "playground" not in t:
            print("NO ANCHOR", p, u)
            bad += 1
print(n, "links,", bad, "bad")
