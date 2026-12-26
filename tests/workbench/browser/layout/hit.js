// hit.js: along a line, what does Chromium find? one body per line on stdin
const { chromium } = require('playwright'), fs = require('fs');
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 300, height: 200 } });
for (const h of fs.readFileSync(0, 'utf8').split('\n').filter(x => x)) { await p.setContent('<!DOCTYPE html><style>body{margin:0}</style>' + h);
 console.log(h); for (const axis of [0, 1]) console.log('  ' + 'xy'[axis] + ': ' + await p.evaluate(axis => { const all = [...document.body.querySelectorAll('*')]; let out = '', last = ''; for (let i = 0; i < 140; i++) { const e = axis ? document.elementFromPoint(50, i) : document.elementFromPoint(i, 50); const n = e ? all.indexOf(e) < 0 ? e.tagName : '' + all.indexOf(e) : 'null'; if (n != last) out += i + '=' + n + ' '; last = n } return out }, axis)) }
await b.close() })();
