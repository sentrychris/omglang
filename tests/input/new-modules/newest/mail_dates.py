import random, email.utils, subprocess, sys, datetime
r = random.Random(5); L = []
for i in range(20000):
    d, m, y = r.randint(1, 28), r.choice("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()), r.choice([r.randint(1971, 2099), r.randint(71, 99), "%02d" % r.randint(0, 48)])
    day = r.choice(["Mon, ", "Tue ", "", "Wed,", "Thursday, ", "mon, "])
    t = "%d:%02d" % (r.randint(0, 23), r.randint(0, 59)) + r.choice(["", ":%02d" % r.randint(0, 59), ":%02d" % r.randint(0, 59)])
    if r.random() < .1: t = t.replace(":", ".")
    z = r.choice([" +0100", " -0730", " GMT", " EST", " UT", "", " Z", " +0000 (UTC)", "+0200", "-0500", " +01:00", " GMT+0100", " CET", " MEZ", " PDT", " +100", " \"GMT\"", " est", " -0000", " A"])
    m2 = r.choice([m, m, m.lower(), m.upper(), {"Sep": "Sept", "Jan": "January"}.get(m, m)])
    L.append(r.choice([f"{day}{d} {m2} {y} {t}{z}", f"{day}{d} {m2} {y} {t}{z}", f"{day}{d:02d}-{m2}-{y} {t}{z}", f"{day}{m2} {d} {t} {y}", f"{day}{m2} {d}, {y} {t}{z}", f"{day}{d} {m2} {y}  {t}{z}", f"{y}-{r.randint(1,12):02d}-{d:02d} {t}{z}"]))
open("d.txt", "w").write("\n".join(L) + "\n")
got = subprocess.run([sys.argv[1], "d.txt"], capture_output=True, text=True).stdout.split("\n")
from collections import defaultdict
seen = defaultdict(list); same = 0
for l, g in zip(L, got):
    try: w = str(email.utils.mktime_tz(email.utils.parsedate_tz(l)) * 1000)
    except Exception: w = "none"
    if w == g: same += 1
    else:
        k = ("none" if g == "none" else "x", "none" if w == "none" else "x", l.split()[-1] if g != "none" and w != "none" else "", "." in l, l[4:5] == "-" and l[:2] in ("19", "20"))
        seen[k].append((l, w, g))
print(same, "same")
for k, v in sorted(seen.items(), key=lambda x: -len(x[1]))[:25]: print(len(v), k, *v[:3], sep="\n     ")
