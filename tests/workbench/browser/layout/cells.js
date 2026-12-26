// cells.js: 240 small boxes that scroll, in Chromium and ours; keep those alike and with something to see
const { chromium } = require('playwright'), fs = require('fs'), { execFile, execFileSync } = require('child_process');
let seed = +process.argv[2]; const N = 48 * 5, D = '/tmp/w/geo/mk/';
const R = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296 }, B = n => Math.floor(R() * n), P = l => l[B(l.length)], M = p => R() < p;
const size = () => P([15, 20, 30, 40, 55, 70, 90]) + 'px';
const box = (deep, first) => { const st = []; if (M(.85)) st.push('background:' + P(['#fcc', '#cfc', '#ccf', '#ffc', '#fcf', '#cff', '#888', '#48c', '#c84'])); const roll = first || M(.4);
  if (roll) st.push('overflow:' + P(['auto', 'auto', 'hidden', 'hidden auto', 'auto hidden', 'clip'])); if (roll || M(.6)) st.push('height:' + size()); if (M(.5)) st.push('width:' + P([size(), 'calc(100% + 40px)', 'calc(100% - 20px)', '200px']));
  if (M(.3)) st.push('padding:' + P(['5px', '3px 9px', '0 0 12px'])); if (M(.3)) st.push('border:' + P(['2px solid', '1px solid;border-left-width:6px'])); if (M(.3)) st.push('margin:' + P(['6px', '0 0 9px', '4px 11px', '-3px']));
  const pos = P(['', '', '', '', 'sticky', 'sticky', 'relative', 'absolute', 'fixed']); if (pos == 'sticky') st.push('position:sticky;' + P(['top', 'bottom', 'top', 'left', 'right']) + ':' + P([0, 5, 12]) + 'px'); else if (pos) { st.push('position:' + pos); if (M(.7)) st.push(P(['top', 'bottom']) + ':' + P([0, 5, 30, -8]) + 'px'); if (M(.7)) st.push(P(['left', 'right']) + ':' + P([0, 5, 30, -8]) + 'px') }
  if (M(.08)) st.push('transform:' + P(['translate(8px,5px)', 'rotate(90deg)', 'scale(2)'])); if (M(.1)) st.push('display:' + P(['flex', 'grid', 'inline-block'])); if (M(.1)) st.push('z-index:' + P([-1, 1, 2])); if (M(.08)) st.push('opacity:.5'); if (roll && M(.15)) st.push('border-radius:9px');
  let kids = ''; if (deep) for (let i = B(4); i >= 0; i--) kids += box(deep - 1); else if (M(.4)) for (let i = B(8); i >= 0; i--) kids += P(['<b></b>', '<b></b>', '<br>']); return `<div style="${st.join(';')}">${kids}</div>` };
const cells = Array.from({ length: N }, () => box(2, true));
(async () => { const head = fs.readFileSync(D + 'shown-head.html', 'utf8'), tail = fs.readFileSync(D + 'shown-tail.html', 'utf8'); const b = await chromium.launch(); const kept = [];
await Promise.all([0, 1, 2, 3, 4].map(async k => { const part = cells.slice(k * 48, k * 48 + 48), f = D + 'c' + k + '.html'; fs.writeFileSync(f, head + part.map(c => `<section>${c}</section>`).join('\n') + '\n' + tail); fs.writeFileSync(D + 'n' + k + '.html', head + part.map(c => `<section>${c}</section>`).join('\n') + '\n');
  const p = await b.newPage({ viewport: { width: 800, height: 824 } }); for (const x of ['c', 'n']) { await p.goto('file://' + D + x + k + '.html'); await p.screenshot({ path: D + x + k + '.png' }) } await p.close();
  await new Promise(d => execFile('/tmp/w/svg/browser', [f, '--page-only', '--size', '800x824', '--screenshot', D + 'o' + k + '.png'], { timeout: 30000 }, d)) })); await b.close();
fs.writeFileSync(D + 'cells.json', JSON.stringify(cells)); console.log(execFileSync('python3', [D + 'cells.py']).toString()) })();
