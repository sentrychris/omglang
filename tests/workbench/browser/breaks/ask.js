// node ask.js IN OUT: IN has one JSON per line: [text, css?, html?]; OUT gets for each the places (in code points) where
// a line ends when there is no room at all
const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const q = fs.readFileSync(process.argv[2], 'utf8').split('\n').filter(x => x).map(x => JSON.parse(x));
  const b = await chromium.launch(); const p = await b.newPage();
  await p.setContent('<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{font:10px Liberation Mono;}div{width:0}</style><body>');
  const out = [];
  for (let i = 0; i < q.length; i += 500) out.push(...await p.evaluate(qs => {
    const ds = qs.map(([t, css, lang]) => { const d = document.createElement('div'); d.style.cssText = css || ''; if (lang) d.lang = lang; d.append(t); document.body.append(d); return d; });
    const r = document.createRange();
    const o = ds.map((d, k) => { const n = d.firstChild, t = [...qs[k][0]]; let at = 0, last = null; const br = [];
      t.forEach((c, j) => { r.setStart(n, at); r.setEnd(n, at + c.length); at += c.length; const rs = r.getClientRects(); if (!rs.length) return; const y = Math.round(rs[rs.length - 1].top); if (last !== null && y > last + 2) br.push(j); last = y; });
      return br; });
    ds.forEach(d => d.remove()); return o; }, q.slice(i, i + 500)));
  await b.close(); fs.writeFileSync(process.argv[3], out.map(x => JSON.stringify(x)).join('\n') + '\n');
})();
