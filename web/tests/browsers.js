// browsers.js SITE|URL BROWSER [PARTS]: the playground on both engines, the games and the GPT
// in chrome, msedge, firefox, webkit or chromium. PARTS are some of VM,JS,games,gpt. URL is that of the site itself, with a / at
// its end. Browsers differ in how deep a program may go: what is well in Chromium on Linux
// can be too much for Chrome on Windows.
const playwright = require('playwright');
const [, , site, name = 'chromium', parts = 'VM,JS,games,gpt'] = process.argv;

const ENDLESS = /donut/; // the example that never ends
const MEANT = /server fault/; // the example that shows an error on purpose
// "waiting for you" is the state of a program that wants a line; asks.js answers one.
let bad = 0;
const ok = (good, text) => {
  console.log((good ? 'ok   ' : 'FAIL ') + text);
  if (!good) bad++;
};

async function open(browser, url) {
  const p = await browser.newPage({ viewport: { width: 1280, height: 860 } });
  p.on('pageerror', (e) => ok(false, `${url}: ${e.message}`));
  await p.goto(url);
  await p.waitForTimeout(1000);
  return p;
}

// Runs the example that is chosen and returns what is wrong with it, or ''.
async function run(p, title) {
  if (/Run/.test(await p.locator('#run').textContent())) await p.click('#run');
  let state = '';
  for (let i = 0; i < 80 && !/done|error|fail|waiting/i.test(state); i++) {
    await p.waitForTimeout(100);
    state = await p.locator('#statusLabel').textContent();
    if (ENDLESS.test(title) && i > 15) break;
  }
  const out = await p.locator('#pane-output').textContent();
  if (/Stop/.test(await p.locator('#run').textContent())) await p.click('#run');
  if (ENDLESS.test(title)) return /[$@#]{3}/.test(out) ? '' : `[${state}] draws nothing`;
  const error = out.split('\n').find((l) => /Error|exceeded|Could not/.test(l) && !MEANT.test(l));
  return error || (/done|waiting/.test(state) && out.trim() ? '' : `[${state}] ${out.slice(0, 80)}`);
}

async function playground(browser, base, engine) {
  const p = await open(browser, base + 'playground/');
  await p.getByText(engine, { exact: true }).first().click();
  const examples = await p.$$eval('#example option', (all) =>
    all.filter((o) => o.value).map((o) => [o.value, o.textContent]),
  );
  const wrong = [];
  for (const [value, title] of examples) {
    await p.selectOption('#example', value);
    await p.waitForTimeout(100);
    const what = await run(p, title);
    if (what) wrong.push(`${title}: ${what}`);
  }
  ok(!wrong.length, `playground on ${engine}: ${examples.length} examples, ${wrong.length} wrong`);
  for (const w of wrong.slice(0, 5)) console.log('       ' + w.slice(0, 200));
  await p.close();
}

async function gpt(browser, base) {
  const p = await open(browser, base + 'demos/');
  await p.getByText('Start training', { exact: true }).click();
  let says = '';
  for (let i = 0; i < 240 && !/^Done/.test(says); i++) {
    await p.waitForTimeout(1000);
    const now = await p.locator('[data-gpt=says]').textContent();
    if (now === says && i % 30 === 29) console.log(`       ${i + 1} s: ${says}`);
    says = now;
    if (!(await p.getByText('Stop', { exact: true }).last().isVisible())) break;
  }
  says = await p.locator('[data-gpt=says]').textContent();
  const text = (await p.locator('[data-gpt=text]').textContent()).replace(/\n/g, ' / ');
  ok(/^Done/.test(says), `GPT: ${says} It wrote: ${text.slice(0, 100)}`);
  await p.close();
}

async function games(browser, base) {
  const p = await open(browser, base + 'demos/');
  for (const game of await p.locator('.demo').all()) {
    await game.scrollIntoViewIfNeeded();
    await game.locator('.demo-start').click();
    await p.waitForTimeout(8000);
    const says = await game.locator('.demo-says').textContent();
    ok(/^[1-9]\d* pictures/.test(says), `${await game.getAttribute('data-app')}: ${says}`);
    await game.getByText('Stop', { exact: true }).click();
  }
  await p.close();
}

async function all(base, server) {
  const installed = name === 'chrome' || name === 'msedge';
  const browser = await (installed
    ? playwright.chromium.launch({ channel: name })
    : playwright[name].launch());
  console.log(name, browser.version(), 'on', process.platform);
  const PARTS = {
    VM: () => playground(browser, base, 'VM'),
    JS: () => playground(browser, base, 'JS'),
    games: () => games(browser, base),
    gpt: () => gpt(browser, base),
  };
  for (const part of parts.split(',')) {
    await PARTS[part]().catch((e) => ok(false, `${part}: ${e.message.split('\n')[0]}`));
  }
  await browser.close();
  if (server) server.close();
  console.log(bad ? `${bad} wrong` : 'all fine');
  process.exit(bad ? 1 : 0);
}

if (/^https?:/.test(site)) all(site);
else {
  const server = require('./serve.js').serve(site, () =>
    all(`http://127.0.0.1:${server.address().port}/omglang/`, server),
  );
}
