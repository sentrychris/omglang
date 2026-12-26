# grow.sh FROM COUNT STEPS: random changes of a page, in Chromium and ours
cd /tmp/w/dom; export NODE_PATH=$(npm root -g); mkdir -p g; bad=0
for s in $(seq $1 $(($1 + $2 - 1))); do sed "s/|| SEED/|| $s/;s/= NSTEPS/= $3/" grow.html > g/$s.html; done
node -e '
const { chromium } = require("playwright"), fs = require("fs"); (async () => { const b = await chromium.launch(), [f, n] = process.argv.slice(1).map(Number);
for (let s = f; s < f + n; s++) { const p = await b.newPage(); let t = "", done; const end = new Promise(r => done = r); p.on("console", m => { if (m.text() == "end") done(); else t += m.text() + "\n"; }); p.on("pageerror", e => { t += "ERR " + e + "\n"; done(); }); await p.goto("file:///tmp/w/dom/g/" + s + ".html"); await Promise.race([end, new Promise(r => setTimeout(r, 8000))]); fs.writeFileSync("g/" + s + ".c", t); await p.close(); } await b.close(); })();' $1 $2 &
seq $1 $(($1 + $2 - 1)) | xargs -P 3 -I{} sh -c 'timeout 60 /tmp/w/svg/browser --console --dump --wait 3000 g/{}.html 2>&1 | sed "/^<!DOCTYPE/,\$d;/^<html>/,\$d;/^end$/d" > g/{}.o'
wait
for s in $(seq $1 $(($1 + $2 - 1))); do cmp -s g/$s.c g/$s.o || { bad=$((bad+1)); echo "seed $s line $(cmp g/$s.c g/$s.o 2>&1 | sed 's/.*line //')"; }; done | head -${4:-12}
