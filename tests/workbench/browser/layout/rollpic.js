// roll.js SEED N [SHOW]: pages with boxes that scroll, made up at random, in Chromium and in ours
const { chromium } = require('playwright'), fs = require('fs'), { execFileSync } = require('child_process');
let seed = +process.argv[2]; const N = +process.argv[3], SHOW = +(process.argv[4] || 3), MORE = process.argv[5] || '';
const R = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296 };
const B = n => Math.floor(R() * n), P = l => l[B(l.length)], M = p => R() < p;
const size = () => P([20, 30, 45, 60, 80, 110, 150]);
function box(deep) {
  const st = []; if (M(.8)) st.push('background:' + P(['#fcc','#cfc','#ccf','#ffc','#fcf','#cff','#888','#48c','#c84'])); const roll = M(.45);
  if (roll) st.push('overflow:' + P(['auto', 'scroll', 'hidden', 'auto', 'hidden auto', 'auto hidden', 'clip', 'visible']));
  if (roll || M(.5)) st.push('height:' + size() + 'px'); else if (M(.15)) st.push('max-height:' + size() + 'px');
  if (M(.5)) st.push('width:' + P([size() + 'px', 'calc(100% + 40px)', 'calc(100% - 40px)', '300px']));
  if (M(.3)) st.push('padding:' + P(['5px', '3px 9px', '0 0 12px', '7px 0 0 4px']));
  if (M(.3)) st.push('border:' + P(['2px solid', '1px solid;border-left-width:6px']));
  if (M(.3)) st.push('margin:' + P(['6px', '0 0 9px', '4px 11px', '-3px', '0 0 0 -5px']));
  if (M(.12)) st.push('float:' + P(['left', 'right']));
  const pos = P(['', '', '', '', '', 'relative', 'relative', 'absolute', 'absolute', MORE.includes('f') ? 'fixed' : 'relative']);
  if (pos) { st.push('position:' + pos); if (M(.7)) st.push(P(['top', 'bottom']) + ':' + P([0, 5, 30, -8, 70]) + 'px'); if (M(.7)) st.push(P(['left', 'right']) + ':' + P([0, 5, 30, -8, 90]) + 'px'); }
  else if (MORE.includes('s') && M(.4)) st.push('position:sticky;' + P(['top', 'bottom', 'top', 'left']) + ':' + P([0, 5, 12]) + 'px');
  if (M(.08)) st.push('transform:' + P(['translate(8px,5px)', 'rotate(90deg);transform-origin:20px 20px']));
  if (M(.12)) st.push('display:' + P(['flex', 'grid', 'inline-block', 'flex;flex-direction:column']));
  if (M(.08)) st.push('z-index:' + P([-1, 1, 2]));
  if (M(.06)) st.push('opacity:.5');
  
  // (Chromium finds what lies under the border of a box that is drawn on its own)
  if (roll && /position|transform|z-index|opacity|flex|grid/.test(st.join(';'))) for (let i = st.length; i--;) if (st[i].startsWith('border:')) st.splice(i, 1);
  let kids = '';
  if (deep > 0) for (let i = B(4); i >= 0; i--) kids += box(deep - 1);
  else if (M(.4)) kids = Array.from({ length: 1 + B(8) }, () => P(['<b></b>', '<b></b>', '<b style="width:' + size() + 'px"></b>', ' ', '<br>'])).join('');
  return `<div style="${st.join(';')}">${kids}</div>`;
}
const pages = []; for (let i = 0; i < N; i++) pages.push([Array.from({ length: 1 + B(2) }, () => box(2)).join(''), 1 + B(1e9)]);
const page = (h, s) => `<!DOCTYPE html><style>*{scrollbar-width:none}body{margin:8px;font-size:0;line-height:0}b{display:inline-block;width:13px;height:11px;background:#226}</style><body>${h}<script>
let S = ${s}; const rnd = n => { S = (Math.imul(S, 1664525) + 1013904223) >>> 0; return Math.floor(S / 4294967296 * n) };
for (const e of document.querySelectorAll('div')) if (rnd(3) == 0) { e.scrollTop = [10, 25, 1000, 3][rnd(4)]; e.scrollLeft = [0, 12, 500, 7][rnd(4)] }
</script>`;
const dir = '/tmp/w/geo/rp/'; fs.mkdirSync(dir, { recursive: true });
let browser, turn = 0;
async function compare(list) { const base = dir + process.pid + '-' + (turn++) + '-';
  const p = await browser.newPage({ viewport: { width: 500, height: 358 } });
  const names = list.map((x, i) => base + i); list.forEach((x, i) => fs.writeFileSync(names[i] + '.html', page(x[0], x[1])));
  const ours = (async () => { let next = 0; await Promise.all([0, 1, 2].map(async () => { while (next < names.length) { const n = names[next++]; await new Promise(done => require('child_process').execFile('/tmp/w/svg/browser', ['--size', '512x400', '--screenshot', n + '-o.png', n + '.html'], { timeout: 20000 }, e => { if (e) console.log('ours ' + n + ' ' + e.message.slice(0, 200)); done() })) } })) })();
  for (const n of names) { await p.goto('file://' + n + '.html'); await p.screenshot({ path: n + '-c.png' }) }
  await p.close(); await ours;
  const out = execFileSync('python3', ['/tmp/w/geo/rollpic.py', ...names]).toString().trim().split('\n').map(Number);
  return out }
const smaller = html => { const out = [];
  // without an element (or with what is in it in its place), and without one declaration
  const re = /<(\/?)(div|b|br)([^>]*)>/g; let m; const open = [];
  while (m = re.exec(html)) { if (m[1]) { const o = open.pop(); if (o) { out.push(html.slice(0, o[0]) + html.slice(re.lastIndex)); if (o[2] == 'div') out.push(html.slice(0, o[0]) + html.slice(o[1], m.index) + html.slice(re.lastIndex)) } } else if (m[2] == 'br') out.push(html.slice(0, m.index) + html.slice(re.lastIndex)); else open.push([m.index, re.lastIndex, m[2]]) }
  const st = /style="([^"]*)"/g; while (m = st.exec(html)) { const l = m[1].split(';'); if (l[0] !== '') l.forEach((_, i) => out.push(html.slice(0, m.index) + 'style="' + l.filter((_, j) => j != i).join(';') + '"' + html.slice(st.lastIndex))) }
  return out.sort((a, b) => a.length - b.length); };

(async () => { browser = await chromium.launch(); const r = await compare(pages); const bad = r.map((x, i) => [x, i]).filter(x => x[0] > 0);
  console.log(bad.length + ' of ' + r.length + ' differ');
  for (const [d, i] of bad.slice(0, SHOW)) { let [h, s] = pages[i], best = d; for (let t = 0; t < 12; t++) { const c = smaller(h).slice(0, 24); if (!c.length) break; const q = await compare(c.map(y => [y, s])); const j = q.findIndex(y => y > 20); if (j < 0) break; h = c[j]; best = q[j] } console.log('--- ' + i + ' ' + best + ' pixels, seed ' + s + ' ' + h) }
  await browser.close() })();
