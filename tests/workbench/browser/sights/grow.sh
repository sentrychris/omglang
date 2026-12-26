# grow.sh FROM COUNT STEPS: random changes of a page, in Chromium and ours
cd /tmp/w/see; export NODE_PATH=$(npm root -g); mkdir -p g; bad=0
for s in $(seq $1 $(($1 + $2 - 1))); do sed "s/|| SEED/|| $s/;s/= STEPS/= $3/;s/TURN ?/${TURN:-0} ?/;s/FLOATS ?/${FLOATS:-0} ?/" grow.html > g/$s.html; done
node -e '
const { chromium } = require("playwright"), fs = require("fs"); (async () => { const b = await chromium.launch(), [f, n] = process.argv.slice(1).map(Number);
for (let s = f; s < f + n; s++) { const p = await b.newPage(); let t = "", done; const end = new Promise(r => done = r); p.on("console", m => { if (m.text() == "end") done(); else t += m.text() + "\n"; }); p.on("pageerror", e => { t += "ERR " + e + "\n"; done(); }); await p.goto("file:///tmp/w/see/g/" + s + ".html"); await Promise.race([end, new Promise(r => setTimeout(r, 8000))]); fs.writeFileSync("g/" + s + ".c", t); await p.close(); } await b.close(); })();' $1 $2 &
seq $1 $(($1 + $2 - 1)) | xargs -P 3 -I{} sh -c 'timeout 60 /tmp/w/svg/browser --console --dump --wait 6000 --size 1280x720 --page-only g/{}.html 2>&1 | sed "/^<!DOCTYPE/,\$d;/^<html>/,\$d;/^end$/d" > g/{}.o'
wait
for s in $(seq $1 $(($1 + $2 - 1))); do python3 same.py g/$s.c g/$s.o > g/$s.d || { bad=$((bad+1)); echo "seed $s line $(sed 's/.*line //' g/$s.d)"; }; done | head -${4:-12}
