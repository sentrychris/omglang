// Programs that want a line from the keyboard: in the playground with both
// engines, and in an editor of another page.
//   node web/tests/asks.js SITE [chrome|msedge|firefox|webkit|chromium]
const playwright = require('playwright');
const { serve } = require('./serve.js');

const [, , site, name = 'chromium'] = process.argv;

const PROGRAM = `;;;omg
alloc secret := random_bytes(4)
print("Your name? ")
alloc name := stdin_readline()
emit f"Hello {name}"
try {
    print("And yours? ")
    emit stdin_readline()
} except e {
    emit "caught"
}
sleep_ms(200)
emit f"{stdin_readline()} {secret == secret[:]}"
`;
const WANTED = 'Your name? Ada\nHello Ada\nAnd yours? OMG\nOMG\nfalse true\n';

const server = serve(site, async () => {
  const base = `http://127.0.0.1:${server.address().port}/omglang/`;
  const channel = /^(chrome|msedge)$/.test(name) ? name : undefined;
  const browser = await playwright[channel ? 'chromium' : name].launch({ channel });
  let bad = 0;

  const talk = async (page, where, output) => {
    for (const key of ['Ada', 'OMG', null]) {
      const asks = await page.waitForSelector('.term-ask:focus', { timeout: 15000 }).catch(() => null);
      if (!asks) break;
      if (key === null) await page.keyboard.press('Control+d');
      else {
        await page.keyboard.type(key);
        await page.keyboard.press('Enter');
      }
    }
    await page.waitForFunction(([at, end]) => document.querySelector(at).textContent.includes(end), [output, 'false true'], { timeout: 15000 }).catch(() => {});
    const said = await page.locator(output).first().evaluate((e) => e.textContent);
    if (!said.includes(WANTED)) {
      bad++;
      console.log(`${where}: ${JSON.stringify(said)}`);
    }
  };

  for (const engine of ['vm', 'js']) {
    const page = await browser.newPage();
    await page.goto(base + 'playground/');
    await page.locator('textarea').first().fill(PROGRAM);
    // To choose an engine runs the program as well.
    await page.locator(`button[data-engine="${engine}"]`).click();
    await talk(page, `the playground, ${engine}`, '#pane-output');
    await page.close();
  }

  const page = await browser.newPage();
  await page.goto(base);
  // It runs its own program first.
  await page.waitForFunction(() => document.querySelector('.snippet-out').textContent.startsWith('Output ·'));
  await page.locator('.snippet textarea').first().fill(PROGRAM);
  await page.keyboard.press('Control+Enter');
  await talk(page, 'the front page', '.snippet-out');

  console.log(bad ? `${bad} of 3 wrong` : 'all 3 conversations fine');
  await browser.close();
  server.close();
  process.exitCode = bad ? 1 : 0;
});
