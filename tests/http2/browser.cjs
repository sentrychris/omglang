// A page in Chromium that asks tests/http2/app.omg for many things at once.
//
//     node browser.cjs ADDRESS
const { chromium } = require("playwright");
(async () => {
    const browser = await chromium.launch();
    const page = await (await browser.newContext({ ignoreHTTPSErrors: true })).newPage();
    const answer = await page.goto(process.argv[2] + "/");
    console.log((await answer.text()).trim());
    console.log(await page.evaluate(async () => {
        const one = async i => {
            const body = new Uint8Array(i * 1500).map((_, k) => k * i);
            const r = await fetch("/back", { method: "POST", body });
            const back = new Uint8Array(await r.arrayBuffer());
            return back.length === body.length && back.every((x, k) => x === body[k]);
        };
        const good = (await Promise.all([...Array(150).keys()].map(one))).filter(x => x).length;
        const large = (await (await fetch("/bytes/9000000")).arrayBuffer()).byteLength;
        document.cookie = "a=1"; document.cookie = "b=2";
        const echo = await (await fetch("/echo")).json();
        const lines = await (await fetch("/lines/10")).text();
        const stop = new AbortController();
        const late = fetch("/wait/9000", { signal: stop.signal }).catch(e => e.name);
        setTimeout(() => stop.abort(), 50);
        const ways = new Set(performance.getEntriesByType("resource").map(e => e.nextHopProtocol));
        return `${good} of 150, ${large} bytes, ${echo.version}, ${echo.headers.cookie}, ${lines.split("\n").length - 1} lines, ${await late}, by ${[...ways]}`;
    }));
    await browser.close();
})().catch(e => { console.log(String(e).slice(0, 500)); process.exit(1); });
