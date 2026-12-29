// Pages about dates, in Chromium and in ours, wherever the user is.
//
//     NODE_PATH=$(npm root -g) node tests/browser/dates.js PAGE ZONE,ZONE [LANGUAGE] > want.txt
//     NODE_PATH=$(npm root -g) node tests/browser/dates.js --with BROWSER [--seeds FROM-TO] PAGE ZONE,ZONE
//
// The first writes what the page prints in Chromium: that is how the files want/js-dates-*.txt and
// want/js-intl-dates.txt were made, one zone after the other, each behind "== ZONE". The second prints
// each line on which our browser differs, and how many are the same. With --seeds the page
// is opened once for each number, which it takes in place of its own `let seed = ...`, so
// that it makes up other dates.
"use strict";
const { chromium } = require("playwright"), { spawnSync } = require("child_process"), fs = require("fs"), path = require("path"), os = require("os");
const args = process.argv.slice(2), option = name => { const at = args.indexOf(name); return at < 0 ? "" : args.splice(at, 2)[1]; };
const ours = option("--with"), seeds = option("--seeds"), most = +(option("--show") || 20), [page, zones, locale = "en-US"] = args;

(async () => {
    const browser = await chromium.launch(), text = fs.readFileSync(page, "utf8"), folder = fs.mkdtempSync(path.join(os.tmpdir(), "dates-"));
    const [from, to] = seeds ? seeds.split("-").map(Number) : [0, 0], kinds = {};
    let same = 0, other = 0;
    for (const zone of zones.split(",")) for (let seed = from; seed <= to; seed++) {
        const file = path.join(folder, "page.html"), lines = [];
        fs.writeFileSync(file, seeds ? text.replace(/let seed = \d+/, "let seed = " + seed) : text);
        const context = await browser.newContext({ timezoneId: zone, locale }), tab = await context.newPage();
        tab.on("console", m => lines.push(m.text())); tab.on("pageerror", e => lines.push("error: " + e));
        await tab.goto("file://" + file); await context.close();
        const want = lines.join("\n").split("\n");
        if (!ours) { console.log("== " + zone + "\n" + want.join("\n")); continue; }
        const run = spawnSync(ours, ["--console", "--dump", "--wait", "60000", file], { env: { ...process.env, TZ: zone }, encoding: "utf8", maxBuffer: 1 << 30 });
        const got = run.stdout.replace(/\r/g, "").split("\n"), end = got.findIndex(l => /^<!DOCTYPE|^<html>/.test(l)); got.length = end < 0 ? got.length : end;
        for (let i = 0; i < Math.max(want.length, got.length); i++) {
            if (want[i] === got[i]) { same++; continue; }
            const kind = String(want[i]).split(" ")[0]; kinds[kind] = (kinds[kind] || 0) + 1;
            if (other++ >= most) continue;
            const [a, b] = [String(want[i]), String(got[i])]; let at = 0; while (at < a.length && a[at] == b[at]) at++;
            const cut = s => s.length < 200 ? s : s.slice(0, 80) + " ... " + s.slice(Math.max(80, at - 40), at + 80);
            console.log(`${zone} ${seeds ? seed : ""}\n  want ${cut(a)}\n  got  ${cut(b)}`);
        }
    }
    fs.rmSync(folder, { recursive: true }); await browser.close();
    if (ours) console.log(`${same} the same, ${other} different`, other ? JSON.stringify(kinds) : "");
})();
