// tests/browser/keys.js
//
// Makes tests/browser/want/js-keys.txt, what Chromium prints while the keys
// in pages/js/keys.txt are pressed on pages/js/keys.html, and js-focus.txt,
// what it prints for pages/js/focus.html. Needs Playwright
// (https://playwright.dev) and its Chromium:
//
//     node tests/browser/keys.js

const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const pages = path.join(__dirname, 'pages', 'js');

(async () => {
  const browser = await chromium.launch();
  const said = async (name, act) => {
    const page = await browser.newPage({ viewport: { width: 1000, height: 600 } });
    const lines = [];
    // Chromium says itself why it leaves an autofocus alone
    page.on('console', m => { if (!m.text().startsWith('Autofocus processing was blocked')) lines.push(m.text().trimEnd() + '\n') });
    await page.goto('file://' + path.join(pages, name));
    await act(page);
    await page.close();
    return lines.join('');
  };
  const save = (name, text) => fs.writeFileSync(path.join(__dirname, 'want', name), text);
  save('js-keys.txt', await said('keys.html', async page => {
    for (const key of fs.readFileSync(path.join(pages, 'keys.txt'), 'utf8').split(/\s+/)) {
      if (key) await page.keyboard.press(key);
    }
  }));
  let all = '';
  for (const part of ['', '#main', '#plain']) {
    all += await said('focus.html' + part, page => page.waitForTimeout(1500));
  }
  save('js-focus.txt', all);
  await browser.close();
})();
