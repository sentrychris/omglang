// demos.js SITE OUT [part]: drives every live demo of the site in Chromium and says what happened.
const { chromium, devices } = require('playwright');
const http = require('http'),
  fs = require('fs'),
  path = require('path');
const [, , root, out, only] = process.argv;
const mt = {
  html: 'text/html',
  js: 'text/javascript',
  css: 'text/css',
  svg: 'image/svg+xml',
  webp: 'image/webp',
  jpg: 'image/jpeg',
  mp4: 'video/mp4',
  gz: 'application/gzip',
  omg: 'text/plain',
};
let bad = 0;
const ok = (c, t) => {
  console.log((c ? 'ok   ' : 'FAIL ') + t);
  if (!c) bad++;
};
const s = http
  .createServer((q, r) => {
    let p = path.join(root, decodeURIComponent(q.url.split('?')[0]).replace(/^\/omglang/, ''));
    if (fs.existsSync(p) && fs.statSync(p).isDirectory()) p = path.join(p, 'index.html');
    if (!fs.existsSync(p)) {
      r.writeHead(404);
      return r.end();
    }
    r.writeHead(200, {
      'content-type': mt[p.split('.').pop()] || 'application/octet-stream',
      'content-length': fs.statSync(p).size,
    });
    fs.createReadStream(p).pipe(r);
  })
  .listen(0, async () => {
    const U = `http://127.0.0.1:${s.address().port}/omglang/`;
    const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
    const open = async (u, o = {}) => {
      const c = await b.newContext({
        viewport: { width: 1280, height: 860 },
        colorScheme: 'dark',
        ...o,
      });
      const p = await c.newPage();
      p.on('pageerror', (e) => ok(false, u + ' ' + e.message));
      p.on('console', (m) => {
        if (m.type() === 'error') ok(false, u + ' ' + m.text());
      });
      await p.goto(U + u);
      await p.waitForTimeout(600);
      return p;
    };
    const says = (p, i) => p.locator('.demo .demo-says').nth(i).textContent();
    const pixels = (p, i) =>
      p.evaluate((i) => {
        const c = document.querySelectorAll('.demo')[i].querySelector('canvas');
        if (!c) return 0;
        const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data;
        const s = new Set();
        for (let k = 0; k < d.length; k += 4) s.add((d[k] << 16) | (d[k + 1] << 8) | d[k + 2]);
        let h = 0;
        for (let k = 0; k < d.length; k += 97) h = (h * 31 + d[k]) | 0;
        return [s.size, h, c.width, c.height];
      }, i);
    const parts = {
      async doom() {
        const p = await open('');
        await p.locator('#play').scrollIntoViewIfNeeded();
        await p.click('.demo-start');
        await p.waitForSelector('.demo.is-on', { timeout: 30000 });
        await p.waitForTimeout(3200);
        const a = await pixels(p, 0);
        ok(a[0] > 50, 'doom draws ' + a);
        ok(/pictures a second, on your/.test(await says(p, 0)), 'doom says: ' + (await says(p, 0)));
        await p.keyboard.down('w');
        await p.waitForTimeout(700);
        await p.keyboard.up('w');
        const c = await pixels(p, 0);
        ok(c[1] !== a[1], 'doom moves with W');
        await p.keyboard.press('Space');
        await p.waitForTimeout(150);
        await p.locator('.demo').screenshot({ path: out + '/doom.png' });
        await p.evaluate(() => scrollTo(0, 0));
        await p.waitForTimeout(1500);
        ok(/Paused/.test(await says(p, 0)), 'doom out of sight: ' + (await says(p, 0)));
        const x = await pixels(p, 0);
        await p.waitForTimeout(700);
        ok((await pixels(p, 0))[1] === x[1], 'doom stands still');
        await p.locator('#play').scrollIntoViewIfNeeded();
        await p.waitForTimeout(1500);
        ok((await pixels(p, 0))[1] !== x[1], 'doom goes on: ' + (await says(p, 0)));
        await p.locator('.demo-canvas').click();
        ok(
          (await p.evaluate(() => document.activeElement.tagName)) === 'CANVAS',
          'a click gives it the keys',
        );
        await p.keyboard.press('Escape');
        await p.waitForTimeout(700);
        ok(await p.locator('.demo-start').isVisible(), 'Escape ends it');
        await p.click('.demo-start');
        await p.waitForSelector('.demo.is-on', { timeout: 30000 });
        await p.getByRole('button', { name: 'Stop' }).click();
        ok(await p.locator('.demo-start').isVisible(), 'it starts again and Stop ends it');
        await p.context().close();
      },
      async consoles() {
        const p = await open('demos/');
        await p.locator('#gameboy').scrollIntoViewIfNeeded();
        await p.locator('.demo-start').nth(1).click();
        await p.waitForSelector('.demo.is-on', { timeout: 30000 });
        await p.waitForTimeout(3000);
        await p.keyboard.press('Enter');
        await p.waitForTimeout(1500);
        ok(
          (await pixels(p, 1))[0] > 20,
          'GBA draws ' + (await pixels(p, 1)) + ' ' + (await says(p, 1)),
        );
        await p.locator('#gameboy').screenshot({ path: out + '/gba.png' });
        await p
          .locator('.demo-start')
          .nth(1 + 0)
          .isVisible();
        await p.locator('.demo').nth(2).locator('.demo-start').click();
        await p.waitForFunction(
          () => document.querySelectorAll('.demo')[2].classList.contains('is-on'),
          null,
          { timeout: 30000 },
        );
        ok(
          !(await p
            .locator('.demo')
            .nth(1)
            .evaluate((e) => e.classList.contains('is-on'))),
          'starting one stops the other',
        );
        await p.waitForTimeout(3000);
        ok(
          (await pixels(p, 2))[0] > 5,
          'GBC draws ' + (await pixels(p, 2)) + ' ' + (await says(p, 2)),
        );
        await p.context().close();
      },
      async phone() {
        const p = await open('demos/', { ...devices['iPhone 13'], defaultBrowserType: undefined });
        await p.locator('.demo-start').first().tap();
        await p.waitForSelector('.demo.is-on', { timeout: 30000 });
        await p.waitForTimeout(1500);
        ok(await p.locator('.demo-pad').isVisible(), 'phone: buttons are there');
        const a = await pixels(p, 0);
        const box = await p.locator('.c-up').boundingBox();
        const cdp = await p.context().newCDPSession(p);
        await cdp.send('Input.dispatchTouchEvent', {
          type: 'touchStart',
          touchPoints: [{ x: box.x + 20, y: box.y + 20 }],
        });
        await p.waitForTimeout(700);
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
        ok((await pixels(p, 0))[1] !== a[1], 'phone: a button walks');
        await p.screenshot({ path: out + '/phone.png' });
        ok(
          await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth),
          'phone: nothing sticks out',
        );
        await p.context().close();
      },
      async gpt() {
        const p = await open('demos/');
        await p.locator('.gpt').scrollIntoViewIfNeeded();
        await p.click('[data-gpt=start]');
        const t = Date.now();
        await p.waitForFunction(
          () => /^Done/.test(document.querySelector('[data-gpt=says]').textContent),
          null,
          { timeout: 110000 },
        );
        console.log('gpt took', ((Date.now() - t) / 1000).toFixed(1), 's');
        ok(
          (await p.evaluate(() => document.querySelectorAll('[data-gpt=table] tr').length)) === 120,
          'gpt: 120 steps',
        );
        ok((await p.locator('.gpt-heads canvas').count()) === 8, 'gpt: 8 heads');
        const h = await p.locator('.gpt-heads canvas').first().boundingBox();
        await p.mouse.move(h.x + h.width * 0.2, h.y + h.height * 0.6);
        await p.waitForTimeout(100);
        ok(
          await p.locator('.gpt-tip').isVisible(),
          'gpt: ' + (await p.locator('.gpt-tip').textContent()),
        );
        await p.locator('.gpt').screenshot({ path: out + '/gpt.png' });
        await p.locator('[data-gpt=slider]').fill('0');
        console.log(
          'first:',
          (await p.locator('[data-gpt=text]').textContent()).slice(0, 100).replace(/\n/g, '/'),
        );
        await p.context().close();
      },
      async language() {
        const p = await open('learn/');
        const n = await p.locator('.snippet').count();
        const res = await p.evaluate(async () => {
          const r = [];
          for (const b of document.querySelectorAll('.snippet')) {
            const go = [...b.querySelectorAll('button')].find((x) => /run/i.test(x.textContent));
            go.click();
            const o = b.querySelector('.snippet-out');
            for (let i = 0; i < 120; i++) {
              await new Promise((q) => setTimeout(q, 100));
              if (!o.hidden && /ms|error/i.test(o.textContent) && !/Stop/.test(go.textContent))
                break;
            }
            r.push(o.textContent.replace(/\s+/g, ' ').slice(0, 140));
          }
          return r;
        });
        ok(res.length === n && res.every((x) => x), `learn: ${n} snippets ran`);
        res.forEach((x, i) => {
          if (/Error/.test(x)) console.log('   ', i, x);
        });
        await p.context().close();
      },
      async web() {
        const p = await open('os/');
        await p.locator('#web').scrollIntoViewIfNeeded();
        await p.waitForTimeout(5000);
        ok(
          /live|OMG/i.test(await p.locator('#osStatusText').textContent()) &&
            (await p.locator('#osOverlay').isHidden()),
          'little desktop: ' +
            (await p.locator('#osStatusText').textContent()) +
            ' ' +
            (await p.locator('#osFps').textContent()),
        );
        await p.context().close();
        const q = await open('');
        await q.waitForTimeout(1500);
        ok(
          await q.evaluate(() => {
            const v = document.querySelector('video');
            return v.readyState > 0 || v.error === null;
          }),
          'film: ' +
            (await q.evaluate(() => {
              const v = document.querySelector('video');
              return [
                v.readyState,
                v.paused,
                v.duration,
                v.currentTime,
                document.querySelector('[data-film-toggle]').textContent,
              ].join(' ');
            })),
        );
        await q.context().close();
      },
    };
    await Promise.all(
      Object.keys(parts)
        .filter((k) => !only || only.split(',').includes(k))
        .map((k) => parts[k]().catch((e) => ok(false, k + ' ' + e.message.slice(0, 300)))),
    );
    console.log(bad ? bad + ' FAILED' : 'all fine');
    await b.close();
    s.close();
    process.exit(bad ? 1 : 0);
  });
