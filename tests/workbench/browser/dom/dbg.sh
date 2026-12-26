# dbg.sh SEED STEP JS: runs JS (with the page's names) before that step, in both browsers
cd /tmp/w/dom; python3 - "$@" <<'P'
import sys
s=open(f'/tmp/w/dom/g/{sys.argv[1]}.html').read()
k='heard = []; const did = [];'
assert k in s
s=s.replace(k,k+' if (i == '+sys.argv[2]+') { '+sys.argv[3]+' }')
s=s.replace('const pick = a => a[rnd(a.length)];','const pick = a => a[rnd(a.length)]; const log = (...a) => console.log(...a);')
open('/tmp/w/dom/dbg.html','w').write(s)
P
bash /tmp/w/idl/tool/two.sh /tmp/w/dom/dbg.html 1 >/dev/null; grep -a '^##' /tmp/w/idl/qa.txt | cut -c1-${CUT:-500} > da; grep -a '^##' /tmp/w/idl/qb.txt | cut -c1-${CUT:-500} > db; echo "-- chromium"; head -${4:-20} da; echo "-- ours"; head -${4:-20} db
