// Node's fetch and http with a server of std/http (same.omg). node clients.js PORT
"use strict";
const http = require("node:http");
const port = Number(process.argv[2]);
const base = `http://127.0.0.1:${port}`;
let bad = 0;
const check = (name, got, want) => {
    if (JSON.stringify(got) !== JSON.stringify(want)) {
        bad++;
        console.log(`${name}: ${JSON.stringify(got)} and not ${JSON.stringify(want)}`);
    }
};
async function main() {
    const long = "the same words again. ".repeat(100);
    for (const how of ["gzip", "zstd", "gzip, zstd", "identity"]) {
        const r = await fetch(base + "/long", { headers: { "Accept-Encoding": how } });
        if (how.includes("zstd") && Number(process.versions.node.split(".")[0]) < 23) continue; // cannot unpack it itself
        check(`packed with ${how}`, await r.text(), long);
    }
    const r = await fetch(base + "/json", { method: "POST", body: JSON.stringify({ a: "é" }) });
    check("JSON", await r.json(), { a: "é" });
    const wrong = await fetch(base + "/json", { method: "POST", body: "{" });
    check("no JSON", [wrong.status, await wrong.text()], [400, "the body is no JSON\n"]);
    const pieces = new ReadableStream({
        start(c) { for (const s of ["a", "b", "c"]) c.enqueue(new TextEncoder().encode(s)); c.close(); },
    });
    const p = await fetch(base + "/p", { method: "POST", body: pieces, duplex: "half" });
    check("a stream as a body", (await p.text()).split("body=")[1], "abc");
    const go = await fetch(base + "/go?to=/x%20y");
    check("a redirect", [go.redirected, new URL(go.url).pathname], [true, "/x%20y"]);
    const many = await Promise.all(Array.from({ length: 300 }, (_, i) => fetch(`${base}/n/${i}`).then((r) => r.text())));
    check("300 at once", many.filter((s, i) => !s.startsWith(`GET /n/${i} `)), []);
    // Expect: 100-continue, and pipelining by hand is in requests.omg.
    await new Promise((done) => {
        const q = http.request(base + "/p", { method: "POST", headers: { Expect: "100-continue", "Content-Length": 2 } });
        q.on("continue", () => q.end("ok"));
        q.on("response", (r) => { let s = ""; r.on("data", (b) => (s += b)); r.on("end", () => { check("Expect", s.split("body=")[1], "ok"); done(); }); });
    });
    console.log(bad === 0 ? "all as it should be" : `${bad} wrong`);
}
main();
