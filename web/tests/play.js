// play.js SITE: every example of the playground on both engines, and every tab.
const { chromium } = require('playwright');
const { serve } = require('./serve.js');
const root = process.argv[2];
let bad = 0;
const s = serve(root, async () => {
  const b = await chromium.launch();
  const run = async (eng) => {
    const p = await b.newPage({ viewport: { width: 1280, height: 800 } });
    p.on('pageerror', (e) => {
      console.log('ERR', e.message);
      bad++;
    });
    await p.goto(`http://127.0.0.1:${s.address().port}/omglang/playground/`);
    await p.waitForTimeout(1500);
    if (eng === 'JS') await p.locator('text="JS"').first().click({ timeout: 3000 });
    const opts = await p.evaluate(() =>
      [...document.querySelectorAll('#example option')].map((o) => [o.value, o.textContent]),
    );
    const res = [];
    const st = () => p.locator('#statusLabel').textContent();
    for (const [v, t] of opts) {
      await p.selectOption('#example', v);
      await p.waitForTimeout(200);
      let l = '';
      for (let i = 0; i < 60; i++) {
        l = await st();
        if (/done|error|fail|stop|waiting/i.test(l)) break;
        await p.waitForTimeout(100);
      }
      if (
        await p
          .locator('#run')
          .textContent()
          .then((x) => /Run/.test(x))
      )
        await p.click('#run');
      await p.waitForTimeout(200);
      for (let i = 0; i < 80; i++) {
        l = await st();
        if (/done|error|fail|waiting/i.test(l)) break;
        await p.waitForTimeout(100);
      }
      const out = await p.locator('#pane-output').textContent();
      if (/Error|Traceback/.test(out) || !/done|waiting/.test(l) || !out.trim())
        res.push(t + ' [' + l + '] ' + (out.match(/.*Error.*/) || [out.slice(0, 80)])[0]);
    }
    console.log(
      eng,
      opts.length,
      'examples;',
      res.length ? 'look at:\n  ' + res.join('\n  ') : 'none with an error',
    );
    if (eng === 'VM') {
      for (const n of ['Tokens', 'Syntax tree', 'Bytecode', 'C', 'JavaScript', 'Cheat sheet']) {
        await p
          .getByRole('tab', { name: n, exact: true })
          .click({ timeout: 3000 })
          .catch(() => p.locator(`text="${n}"`).first().click({ timeout: 3000 }));
        await p.waitForTimeout(700);
        const l = await p.evaluate(() =>
          [...document.querySelectorAll('[role=tabpanel],.pg-panel,.pg-out')]
            .filter((e) => e.offsetParent)
            .map((e) => e.innerText.length)
            .join(','),
        );
        console.log('  tab', n, l);
      }
    }
    await p.close();
  };
  await Promise.all([run('VM'), run('JS')]);
  await b.close();
  s.close();
  process.exit(bad ? 1 : 0);
});
