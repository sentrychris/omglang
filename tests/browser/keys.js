// tests/browser/keys.js
//
// Makes files in tests/browser/want with what Chromium prints:
//
//   js-keys.txt, js-choose.txt, js-edges.txt
//       while the keys in pages/js/keys.txt are pressed on pages/js/keys.html,
//       and so on; "down:20,35", "move:20,35" and "up:20,35" are the mouse
//   js-writing-keys.txt
//       the same in a smaller window (js-writing-places.txt, -held.txt and
//       -own.txt are not from Chromium)
//   js-focus.txt, js-select.txt, js-ranges.txt, js-writing.txt
//       for the pages of these names alone
//
// Needs Playwright (https://playwright.dev) with its Chromium, and the
// Liberation fonts. Takes a minute.
//
//     node tests/browser/keys.js

const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const pages = path.join(__dirname, 'pages', 'js');

(async () => {
  const browser = await chromium.launch();
  const said = async (name, act, width = 1000, height = 600) => {
    const page = await browser.newPage({ viewport: { width, height } });
    const lines = [];
    // what Chromium says itself (why it leaves an autofocus alone) is no log
    page.on('console', m => { if (m.type() == 'log') lines.push(m.text().trimEnd() + '\n') });
    await page.goto('file://' + path.join(pages, name));
    await act(page);
    await page.close();
    return lines.join('');
  };
  const save = (name, text) => fs.writeFileSync(path.join(__dirname, 'want', name), text);
  const press = async (page, name) => {
    let was = '', clicks = 0;
    for (const key of fs.readFileSync(path.join(pages, name), 'utf8').split(/\s+/)) {
      const mouse = key.match(/^(Shift\+)?(down|move|up):(\d+),(\d+)$/);
      if (mouse) {
        const [, shift, what, x, y] = mouse;
        if (shift) await page.keyboard.down('Shift');
        await page.mouse.move(+x, +y);
        if (what == 'down') {
          // a second time at the same place is a double click
          clicks = was == x + ',' + y ? clicks % 3 + 1 : 1;
          was = x + ',' + y;
        }
        if (what != 'move') await page.mouse[what]({ clickCount: clicks });
        if (shift) await page.keyboard.up('Shift');
      } else if (key) await page.keyboard.press(key);
    }
  };
  for (const name of ['keys', 'choose', 'edges']) {
    save('js-' + name + '.txt', await said(name + '.html', page => press(page, name + '.txt')));
  }
  save('js-writing-keys.txt', await said('writing-keys.html', page => press(page, 'writing-keys.txt'), 800, 600));
  save('js-writing.txt', await said('writing.html', page => page.waitForTimeout(2000)));
  for (const name of ['select', 'ranges']) {
    save('js-' + name + '.txt', await said(name + '.html', page => page.waitForTimeout(500), 600, 700));
  }
  let all = '';
  for (const part of ['', '#main', '#plain']) {
    all += await said('focus.html' + part, page => page.waitForTimeout(1500));
  }
  save('js-focus.txt', all);
  await browser.close();
})();
