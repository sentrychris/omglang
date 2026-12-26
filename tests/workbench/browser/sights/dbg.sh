# dbg.sh SEED STEP JS: what the expression says after that step, in both browsers
cd /tmp/w/see; python3 - "$@" <<'P'
import sys,re
s=open('g/%s.html'%sys.argv[1]).read()
s=s.replace("got = {};\n  }","got = {};\n    if (step == %s) out.push('DBG ' + (%s));\n  }"%(sys.argv[2],sys.argv[3]))
open('g/dbg.html','w').write(s)
P
cat > /tmp/w/see/tool.js <<'P'
const { chromium } = require("playwright"); (async () => { const b = await chromium.launch(), p = await b.newPage(); p.on("console", m => { if (m.text().startsWith("DBG")) console.log("C " + m.text()); }); p.on("pageerror", e => console.log("C " + e)); await p.goto("file:///tmp/w/see/g/dbg.html"); await p.waitForTimeout(+(process.argv[2] || 900)); await b.close(); })();
P
NODE_PATH=$(npm root -g) node /tmp/w/see/tool.js; timeout 60 /tmp/w/svg/browser --console --dump --wait 6000 --size 1280x720 --page-only g/dbg.html 2>&1 | grep "^DBG"
