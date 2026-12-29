// Every page of the site, wide and narrow, dark and light: does something
// stick out at the side, is a file missing, does a script fail? With OUT,
// a picture of each dark page.
//   node web/tests/pages.js SITE [OUT] [manual/,speed/]
const { chromium } = require('playwright');
const fs = require('fs'),
  path = require('path');
const { serve } = require('./serve.js');
const [, , root, out, only] = process.argv;

const pages = [];
(function walk(dir, at) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.isDirectory() && at + e.name !== 'assets') walk(path.join(dir, e.name), `${at}${e.name}/`);
    else if (e.name === 'index.html') pages.push(at);
  }
})(root, '');

const server = serve(root, async () => {
  const base = `http://127.0.0.1:${server.address().port}/omglang/`;
  const browser = await chromium.launch();
  const wanted = pages.filter((p) => !only || only.split(',').some((o) => p.startsWith(o)));
  let bad = 0;
  for (const at of wanted)
    for (const colorScheme of ['dark', 'light'])
      for (const width of [1280, 390]) {
        const page = await browser.newPage({ viewport: { width, height: 900 }, colorScheme });
        const wrong = [];
        page.on('pageerror', (e) => wrong.push(e.message));
        page.on('response', (r) => {
          if (r.status() >= 400 && r.url().startsWith(base)) wrong.push(`${r.status()} ${r.url()}`);
        });
        await page.goto(base + at);
        await page.waitForTimeout(150);
        const over = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
        if (over > 0) {
          const who = await page.evaluate(() =>
            [...document.querySelectorAll('main *')]
              .filter((e) => e.getBoundingClientRect().right > innerWidth + 1 && !e.closest('.table-wrap, pre, .snippet'))
              .slice(0, 3)
              .map((e) => `${e.tagName} ${e.textContent.trim().slice(0, 60)}`),
          );
          wrong.push(`${over} px too wide: ${who.join(' | ')}`);
        }
        if (wrong.length) {
          bad++;
          console.log(`${at || 'the front page'} at ${width}, ${colorScheme}: ${wrong.join('; ')}`);
        }
        if (out && colorScheme === 'dark')
          await page.screenshot({ path: path.join(out, `${at.replace(/\//g, '_') || 'home_'}${width}.png`) });
        await page.close();
      }
  console.log(`${wanted.length} pages, 4 times each: ${bad} with something wrong`);
  await browser.close();
  server.close();
  process.exitCode = bad ? 1 : 0;
});
