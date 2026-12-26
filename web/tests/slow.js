// slow.js BASE: the games on a computer that is too slow for them. Each picture costs 40 ms more.
const { chromium } = require('playwright');
(async () => {
  let bad = 0;
  const ok = (c, t) => {
    console.log((c ? 'ok   ' : 'FAIL ') + t);
    if (!c) bad++;
  };
  const b = await chromium.launch();
  const base = process.argv[2];
  await Promise.all(
    [
      ['', 0, 'w', 'doom'],
      ['demos/', 1, 'Enter', 'gba'],
      ['demos/', 2, 'Enter', 'gbc'],
    ].map(async ([g, i, key, name]) => {
      const p = await b.newPage({
        viewport: { width: 1280, height: 860 },
        reducedMotion: 'reduce',
      });
      p.on('pageerror', (e) => ok(false, e.message));
      await p.route('**/omg-app-worker.js*', async (r) => {
        const q = await r.fetch();
        const t = await q.text();
        await r.fulfill({
          response: q,
          body:
            `const __post=self.postMessage.bind(self);self.postMessage=(m,...a)=>{if(m&&m.type==='frame'||m&&m.type==='draw'||m&&m.pixels){const e=Date.now()+40;while(Date.now()<e);}return __post(m,...a)};const __keys=[];self.addEventListener('message',e=>{if(e.data.kind==='key'||e.data.event?.kind==='key'||/key/.test(JSON.stringify(e.data)))__post({type:'__key',at:Date.now()})});\n` +
            t,
        });
      });
      await p.addInitScript(() => {
        window.__k = 0;
        window.__f = [];
        const W = Worker;
        window.Worker = class extends W {
          constructor(...a) {
            super(...a);
            this.addEventListener('message', (e) => {
              if (e.data.type === '__key') {
                window.__k++;
                e.stopImmediatePropagation();
              } else if (e.data.type === 'frame' || e.data.type === 'draw' || e.data.pixels)
                window.__f.push(performance.now());
            });
          }
        };
      });
      await p.goto(base + g);
      await p.waitForTimeout(600);
      const d = p.locator('.demo').nth(i);
      await d.scrollIntoViewIfNeeded();
      await d.locator('.demo-start').click();
      await p.waitForFunction(
        (i) => document.querySelectorAll('.demo')[i].classList.contains('is-on'),
        i,
        { timeout: 40000 },
      );
      await p.waitForTimeout(3000);
      for (let k = 0; k < 5; k++) {
        await p.keyboard.down(key);
        await p.waitForTimeout(120);
        await p.keyboard.up(key);
      }
      await p.waitForTimeout(600);
      const k = await p.evaluate(() => __k);
      ok(
        k >= 5,
        name + ': ' + k + ' keys arrived, ' + (await d.locator('.demo-says').textContent()),
      );
      const t = await p.evaluate(() => {
        scrollTo(0, document.querySelector('#play') ? 0 : document.body.scrollHeight);
        return performance.now();
      });
      await p.waitForTimeout(2500);
      const f = await p.evaluate((t) => __f.filter((x) => x > t + 900).length, t);
      const all = await p.evaluate(() => __f.length);
      ok(all > 10 && f === 0, `${name}: ${all} pictures, ${f} of them after it was scrolled away`);
      await p.close();
    }),
  );
  console.log(bad ? bad + ' FAILED' : 'all fine');
  await b.close();
})();
