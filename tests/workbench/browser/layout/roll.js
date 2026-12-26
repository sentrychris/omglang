// roll.js SEED N [SHOW]: pages with boxes that scroll, made up at random, in Chromium and in ours
const { chromium } = require('playwright'), fs = require('fs'), { execFileSync } = require('child_process');
let seed = +process.argv[2]; const N = +process.argv[3], SHOW = +(process.argv[4] || 3), MORE = process.argv[5] || '';
const R = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296 };
const B = n => Math.floor(R() * n), P = l => l[B(l.length)], M = p => R() < p;
const size = () => P([20, 30, 45, 60, 80, 110, 150]);
function box(deep) {
  const st = []; const roll = M(.45);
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
  if (M(.08)) st.push('transform:' + P(['translate(8px,5px)', 'scale(2);transform-origin:0 0', 'rotate(90deg);transform-origin:20px 20px']));
  if (M(.12)) st.push('display:' + P(['flex', 'grid', 'inline-block', 'flex;flex-direction:column']));
  if (M(.08)) st.push('z-index:' + P([-1, 1, 2]));
  if (M(.06)) st.push('opacity:.5');
  if (M(.05)) st.push('border-radius:9px');
  // (Chromium finds what lies under the border of a box that is drawn on its own)
  if (roll && /position|transform|z-index|opacity|flex|grid/.test(st.join(';'))) for (let i = st.length; i--;) if (st[i].startsWith('border:')) st.splice(i, 1);
  let kids = '';
  if (deep > 0) for (let i = B(4); i >= 0; i--) kids += box(deep - 1);
  else if (M(.4)) kids = Array.from({ length: 1 + B(8) }, () => P(['<b></b>', '<b></b>', '<b style="width:' + size() + 'px"></b>', ' ', '<br>'])).join('');
  return `<div style="${st.join(';')}">${kids}</div>`;
}
const pages = []; for (let i = 0; i < N; i++) pages.push([Array.from({ length: 1 + B(2) }, () => box(2)).join(''), 1 + B(1e9)]);
const code = `
let S = 0; const rnd = n => { S = (Math.imul(S, 1664525) + 1013904223) >>> 0; return Math.floor(S / 4294967296 * n) };
function measure(html, s) { S = s; scrollTo(0, 0); document.body.innerHTML = html; const all = [...document.body.querySelectorAll('div')]; const out = []; const r = x => Math.round(x * 10) / 10;
  const say = w => out.push(w);
  for (const [i, e] of all.entries()) say('size ' + i + ' ' + e.scrollWidth + 'x' + e.scrollHeight + ' ' + e.clientWidth + 'x' + e.clientHeight);
  say('page ' + document.documentElement.scrollWidth + 'x' + document.documentElement.scrollHeight);
  for (let t = 0; t < 3; t++) {
    const moved = []; for (const [i, e] of all.entries()) if (rnd(3) == 0) { e.scrollTop = [10, 25, 1000, 3][rnd(4)]; e.scrollLeft = [0, 12, 500, 7][rnd(4)]; if (e.scrollTop || e.scrollLeft) moved.push(i + ':' + e.scrollLeft + ',' + e.scrollTop) }
    if (t == 2) scrollTo(5, 20);
    say(t + ' moved ' + moved.join(' ') + ' page ' + scrollX + ',' + scrollY);
    for (const [i, e] of all.entries()) { const b = e.getBoundingClientRect(); say(t + ' at ' + i + ' ' + [b.x, b.y, b.width, b.height].map(r) + ' ' + e.offsetLeft + ',' + e.offsetTop) }
    const name = e => e ? e.tagName == 'B' ? 'b' + [...document.querySelectorAll('b')].indexOf(e) : e.tagName == 'DIV' ? '' + all.indexOf(e) : e.tagName : 'null';
    const at = (x, y) => name(document.elementFromPoint(x, y));
    // where Chromium itself is not sure to a pixel, nothing is compared
    const near = (x, y, n) => typeof JUDGE == 'undefined' ? '' : [[-1, -1], [1, 1], [-1, 1], [1, -1]].every(d => at(x + d[0], y + d[1]) == n) ? '' : '~';
    for (let y = 3; y < 400; y += 21) { let row = ''; for (let x = 3; x < 500; x += 16) { const n = at(x, y); row += ' ' + n + near(x, y, n) } say(t + ' on y' + y + row) }
  }
  if (all.length) { const e = all[rnd(all.length)]; e.scrollIntoView([true, false, { block: 'center', inline: 'center' }, { block: 'nearest', inline: 'nearest' }][rnd(4)]); say('into view ' + all.indexOf(e) + ' page ' + scrollX + ',' + scrollY + ' ' + all.map((e, i) => e.scrollLeft || e.scrollTop ? i + ':' + e.scrollLeft + ',' + e.scrollTop : '').filter(x => x).join(' ')) }
  return out; }`;

const all = require('os').tmpdir();
let browser;
let turn = 0;
async function compare(pages) {
  const html = `<!DOCTYPE html><style>body{margin:8px;font-size:0;line-height:0}b{display:inline-block;width:13px;height:11px}</style><body></body><script>${code}
for (const [h, s] of ${JSON.stringify(pages).replace(/</g, '\\u003c')}) { let o; try { o = measure(h, s) } catch (e) { o = ['ERR ' + e] } console.log(JSON.stringify(o)) }</script>`;
  const f = `/tmp/w/geo/roll${process.pid}-${turn++}.html`; fs.writeFileSync(f, html);
  const p = await browser.newPage({ viewport: { width: 500, height: 400 } }); const want = []; p.on('console', m => want.push(m.text())); p.on('pageerror', e => console.log('page error', e.message));
  const ours = new Promise(done => require('child_process').execFile('/tmp/w/svg/browser', ['--console', '--page-only', '--size', '500x400', '--dump', f], { maxBuffer: 1 << 28, timeout: 50000 }, (e, out) => { if (e) { console.log('ours: ' + (e.killed ? 'killed ' : '') + e.message.slice(0, 200)); fs.copyFileSync(f, '/tmp/w/geo/fail' + turn + '.html') } done(String(out).split('\n').filter(l => l[0] == '[' || l.startsWith('Unc'))) }));
  await p.addInitScript('window.JUDGE = 1'); await p.goto('file://' + f); await p.close(); const got = await ours; fs.unlinkSync(f);
  return want.map((w, i) => { if (w === got[i]) return false; const a = JSON.parse(w); let g; try { g = JSON.parse(got[i]) } catch { g = [String(got[i])] } const d = a.map((x, j) => alike(x, g[j])).filter(x => x[0] !== x[1]); if (!d.length) return false; return { d, a, k: d[0][0].replace(/[\d.,:-]+/g, '#').split(' ').slice(0, 2).join(' ') } });
}
function alike(a, b) { if (!/^\d on/.test(a) || !b) return [a, b]; const p = a.split(' '), q = b.split(' '); const l = p.map((x, i) => x.endsWith('~') ? ['~', '~'] : [x, q[i]]);
  const run = k => l.map((x, i) => [i, x[k]]).filter((x, i) => i < 3 || l[i][0] !== l[i][1]).map(x => x[0] < 3 ? x[1] : (3 + 16 * (x[0] - 3)) + '=' + x[1]).join(' '); return [run(0), run(1)] }
const smaller = html => { const out = [];
  // without an element (or with what is in it in its place), and without one declaration
  const re = /<(\/?)(div|b|br)([^>]*)>/g; let m; const open = [];
  while (m = re.exec(html)) { if (m[1]) { const o = open.pop(); if (o) { out.push(html.slice(0, o[0]) + html.slice(re.lastIndex)); if (o[2] == 'div') out.push(html.slice(0, o[0]) + html.slice(o[1], m.index) + html.slice(re.lastIndex)) } } else if (m[2] == 'br') out.push(html.slice(0, m.index) + html.slice(re.lastIndex)); else open.push([m.index, re.lastIndex, m[2]]) }
  const st = /style="([^"]*)"/g; while (m = st.exec(html)) { const l = m[1].split(';'); if (l[0] !== '') l.forEach((_, i) => out.push(html.slice(0, m.index) + 'style="' + l.filter((_, j) => j != i).join(';') + '"' + html.slice(st.lastIndex))) }
  return out.sort((a, b) => a.length - b.length); };
(async () => {
  browser = await chromium.launch();
  if (process.argv[2] == '-') { const l = fs.readFileSync(0, 'utf8').split('\n').filter(x => x); const r = await compare(l.map(x => [x, 5])); r.forEach((x, i) => { console.log((x ? 'BAD ' : 'ok  ') + l[i]); if (x && process.env.FULL) console.log(x.a.map(y => '     ' + y).join('\n')); if (x) for (const y of x.d.slice(0, 2)) console.log('   want ' + y[0] + '\n    got ' + y[1]) }); await browser.close(); return }
  const r = await compare(pages); const kinds = {}; let shown = 0; r.forEach(x => { if (x) kinds[x.k] = (kinds[x.k] || 0) + 1 });
  console.log(r.filter(x => x).length + ' of ' + r.length + ' differ', JSON.stringify(kinds));
  await Promise.all(r.map((x, i) => [x, i]).filter(x => x[0]).slice(0, SHOW).map(async ([x, i]) => {
    let [h, s] = pages[i], best = x;
    for (let t = 0; t < 14; t++) { const c = smaller(h).slice(0, 60); if (!c.length) break; const q = await compare(c.map(y => [y, s])); const j = q.findIndex(y => y && y.k == x.k); if (j < 0) break; h = c[j]; best = q[j] }
    console.log('--- ' + i + ' ' + h); for (const y of best.d.slice(0, 2)) console.log('   want ' + y[0] + '\n    got ' + y[1]);
  }));
  await browser.close();
})();
