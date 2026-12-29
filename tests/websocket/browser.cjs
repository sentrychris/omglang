// The same as client.mjs in Chromium, where there is Playwright: browser.cjs HOST:PORT.
// The page is what the server says to those who want no WebSocket, so its origin is right; one
// from elsewhere has to stay outside.
const fs = require("fs");
const { chromium } = require("playwright");
(async () => {
    const place = process.argv[2];
    const browser = await chromium.launch({ args: ["--no-proxy-server"] });
    const page = await browser.newPage();
    const answer = await page.goto(`http://${place}/`);
    console.log(answer.status(), (await page.innerText("body")).trim());
    const talk = fs.readFileSync(__dirname + "/client.mjs", "utf8").split("if (typeof process")[0].replace("export ", "");
    const all = await page.evaluate(`(async () => { ${talk}; const out = []; await talk("ws://${place}/", x => out.push(x)); return out; })()`);
    console.log(all.join("\n"));
    await page.goto(`http://${place.replace("127.0.0.1", "localhost")}/`);
    console.log(await page.evaluate(`new Promise(done => { const w = new WebSocket("ws://${place}/"); w.onopen = () => done("open"); w.onclose = e => done("closed " + e.code); })`));
    await browser.close();
})().catch(e => { console.log(String(e).split("\n")[0]); process.exit(1); });
