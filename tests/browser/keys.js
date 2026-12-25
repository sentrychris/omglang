// tests/browser/keys.js
//
// Makes tests/browser/want/js-keys.txt: what Chromium prints while the keys
// in pages/js/keys.txt are pressed on pages/js/keys.html. Needs Playwright
// (https://playwright.dev) and its Chromium:
//
//     node tests/browser/keys.js > tests/browser/want/js-keys.txt

const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const pages = path.join(__dirname, 'pages', 'js');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1000, height: 600 } });
  page.on('console', m => console.log(m.text().trimEnd()));
  await page.goto('file://' + path.join(pages, 'keys.html'));
  for (const key of fs.readFileSync(path.join(pages, 'keys.txt'), 'utf8').split(/\s+/)) {
    if (key) await page.keyboard.press(key);
  }
  await browser.close();
})();
