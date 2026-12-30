const { chromium } = require('playwright');
(async () => {
  const N = 1000; let got = 0, codes = {}, ws = [];
  await Promise.all(Array.from({ length: N }, () => new Promise((ok, no) => { const w = new WebSocket('ws://127.0.0.1:18600/live'); ws.push(w); w.onopen = ok; w.onerror = e => no(new Error('refused ' + e.message)); w.onmessage = () => got++; w.onclose = e => codes[e.code] = (codes[e.code] || 0) + 1 })));
  const b = await chromium.launch(); const p = await b.newPage(); await p.goto('http://127.0.0.1:18600/');
  await p.waitForTimeout(1500); const s = await p.evaluate(() => [document.getElementById('n').textContent, window.seen]); console.log('page:', s[0], 'messages:', s[1]);
  const a = got; await new Promise(r => setTimeout(r, 3000)); console.log(N, 'watchers,', Math.round((got - a) / 3), 'messages a second (5000 wanted)');
  const t = Date.now(); const r = await fetch('http://127.0.0.1:18600/health'); console.log('health', r.status, Date.now() - t, 'ms');
  for (let i = 0; i < 500; i++) ws[i].close(); await new Promise(r => setTimeout(r, 600)); const c = await (await fetch('http://127.0.0.1:18600/product/3')).json(); console.log('after 500 have left:', c, await p.evaluate(() => document.getElementById('n').textContent), JSON.stringify(codes)); codes = {};
  process.kill(+process.argv[2], 'SIGTERM'); const t2 = Date.now(); while (Object.values(codes).reduce((x, y) => x + y, 0) < 500 && Date.now() - t2 < 12000) await new Promise(r => setTimeout(r, 20));
  console.log('stop: all closed after', Date.now() - t2, 'ms', JSON.stringify(codes), 'page:', await p.title()); await b.close(); process.exit(0);
})().catch(e => { console.log('FAILED', e.message); process.exit(1) });
