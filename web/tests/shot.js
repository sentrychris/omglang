const { chromium } = require('playwright');
(async () => {
  const [, , root, out, ...pages] = process.argv;
  const { serve } = require('./serve.js');
  const s = serve(root, async () => {
    const port = s.address().port;
    const b = await chromium.launch();
    const jobs = [];
    for (const w of (process.env.W || '1280,390').split(',').map(Number)) {
      const c = await b.newContext({
        viewport: { width: w, height: w > 600 ? 800 : 844 },
        colorScheme: process.env.SCHEME || 'dark',
        reducedMotion: 'reduce',
      });
      for (const g of pages)
        jobs.push(async () => {
          const p = await c.newPage();
          p.on('console', (m) => {
            if (m.type() == 'error') console.log(w, g, m.text());
          });
          p.on('pageerror', (e) => console.log(w, g, 'ERR', e.message));
          p.on('response', (r) => {
            if (r.status() >= 400) console.log(w, g, r.status(), r.url());
          });
          await p.goto(`http://127.0.0.1:${port}/omglang/${g}`);
          await p.evaluate(async () => {
            for (const i of document.images) {
              i.loading = 'eager';
            }
            for (let y = 0; y < document.body.scrollHeight; y += 700) {
              scrollTo(0, y);
              await new Promise((r) => setTimeout(r, 40));
            }
            scrollTo(0, 0);
          });
          await p.waitForTimeout(+(process.env.WAIT || 2500));
          const ov = await p.evaluate(() => [
            document.documentElement.scrollWidth,
            innerWidth,
            document.documentElement.scrollHeight,
          ]);
          console.log(w, g || 'home', ov.join(' '));
          await p.screenshot({
            path: `${out}/${(g || 'home').replace(/\W+/g, '_').replace(/_$/, '')}_${w}${process.env.SCHEME == 'light' ? '_light' : ''}.png`,
            fullPage: true,
          });
          await p.close();
        });
    }
    for (let i = 0; i < jobs.length; i += 3)
      await Promise.all(jobs.slice(i, i + 3).map((f) => f()));
    await b.close();
    s.close();
  });
})();
