// tests/browser/ways.js
//
// Makes tests/browser/want/ways.txt: where Chromium puts every letter, and
// every piece of the elements with an id, of the pages in ways.txt. Needs
// Playwright (https://playwright.dev) and its Chromium:
//
//     node tests/browser/ways.js > tests/browser/want/ways.txt
//
// The tests themselves do not need it. `check.omg ways` prints the same for
// the browser in tools/browser.

const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const here = __dirname;
const font = fs.readFileSync(path.join(here, 'Blocky-Regular.ttf')).toString('base64');
const style = `<!DOCTYPE html><meta charset="utf-8"><style>
@font-face { font-family: Blocky; src: url(data:font/ttf;base64,${font}) }
html { overflow: hidden }
body { margin: 0; font: 20px/30px Blocky } td { font: 20px/30px Blocky }</style><body `;

function look() {
  const n = v => String(Math.round(v * 10) / 10);
  const letters = [];
  const texts = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let t; (t = texts.nextNode());) {
    for (let i = 0; i < t.data.length; i++) {
      if (/\s/.test(t.data[i])) continue;
      const range = document.createRange();
      range.setStart(t, i);
      range.setEnd(t, i + 1);
      const at = [...range.getClientRects()].pop();
      letters.push(`${n(at.left)},${n(at.top)}`);
    }
  }
  const out = [letters.join(' ')];
  const ids = [...document.querySelectorAll('[id]')].map(e => e.id).sort();
  for (const id of ids) {
    const all = [...document.getElementById(id).getClientRects()]
      .filter(r => r.width >= 0.1)
      .map(r => [r.left, r.top, r.right, r.bottom])
      .sort((a, b) => a[1] - b[1] || a[0] - b[0]);
    const one = [];
    for (const p of all) {
      const last = one[one.length - 1];
      if (last && last[1] === p[1] && last[3] === p[3] && p[0] <= last[2] + 0.5) last[2] = Math.max(last[2], p[2]);
      else one.push(p);
    }
    if (one.length) out.push(`  ${id} ` + one.map(p => `${n(p[0])},${n(p[1])}-${n(p[2])},${n(p[3])}`).join(' '));
  }
  return out.join('\n');
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 800, height: 600 } });
  let number = 0;
  for (const line of fs.readFileSync(path.join(here, process.argv[2] || 'ways.txt'), 'utf8').split('\n')) {
    if (line === '' || line.startsWith('#')) continue;
    await page.setContent(style + line + '</body>');
    await page.evaluate(() => document.fonts.ready);
    console.log(`page ${++number}: ` + await page.evaluate(look));
  }
  await browser.close();
})();
