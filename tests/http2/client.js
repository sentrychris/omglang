// What Node's http2 finds out about tests/http2/app.omg: windows, settings, priorities, resets, the end of
// a connection.
//
//     node client.js ADDRESS [CA.pem]      # the last line is "node: N of N right"
const http2 = require("http2"), fs = require("fs"), assert = require("assert");
const [address, ca] = process.argv.slice(2);
let all = 0, right = 0;
const check = (name, ok, more) => { all++; if (ok) right++; else console.log("wrong:", name, more === undefined ? "" : more); };
const pattern = n => { const b = Buffer.alloc(n); for (let i = 0; i < n; i++) b[i] = (i * 7 + (i >> 8)) & 255; return b; };

const connect = (options = {}) => new Promise((done, failed) => {
    const s = http2.connect(address, { ca: ca && fs.readFileSync(ca), servername: "site.test", ...options });
    s.on("error", failed);
    s.on("connect", () => done(s));
});
const ask = (s, headers, body, options = {}) => new Promise(done => {
    const r = s.request(headers, { endStream: body === undefined, ...options });
    const parts = [], out = { code: 0, head: null, first: 0, last: 0 };
    r.on("response", h => { out.head = h; });
    r.on("data", b => { if (!parts.length) out.first = Date.now(); parts.push(b); });
    r.on("error", e => { out.error = e.message; });
    r.on("close", () => { out.code = r.rstCode; out.last = Date.now(); out.body = Buffer.concat(parts); done(out); });
    if (body !== undefined) r.end(body);
    out.r = r;
});
const sleep = ms => new Promise(done => setTimeout(done, ms));

(async () => {
    // A small window, changed in the middle, and a table for headers that changes its size.
    let s = await connect({ settings: { initialWindowSize: 10, headerTableSize: 0 } });
    let r = await ask(s, { ":path": "/bytes/5000" });
    check("a window of ten bytes", r.body.equals(pattern(5000)), r.error);
    s.settings({ initialWindowSize: 1000000, headerTableSize: 4096 });
    r = await ask(s, { ":path": "/bytes/3000000" });
    check("a large one after that", r.body.equals(pattern(3000000)), r.error);
    s.settings({ initialWindowSize: 0 });
    const held = ask(s, { ":path": "/bytes/50000" });
    await sleep(100);
    s.settings({ initialWindowSize: 65535 });
    r = await held;
    check("a window that opens later", r.body.equals(pattern(50000)), r.error);
    s.settings({ maxFrameSize: 100000, enablePush: false });
    r = await ask(s, { ":path": "/back", ":method": "POST" }, pattern(200000));
    check("a body there and back", r.body.equals(pattern(200000)), r.error);

    // Each header of its own, many times: the tables on both sides have to stay the same.
    let good = 0;
    for (let i = 0; i < 300; i++) {
        const own = { ":path": "/echo?" + i, ["x-" + i % 70]: "v".repeat(i % 40) + i, "x-same": "same" };
        if (i % 9 == 0) own.authorization = "secret" + i;
        r = await ask(s, own);
        const got = JSON.parse(r.body);
        if (got.headers["x-" + i % 70] === own["x-" + i % 70] && got.headers["x-same"] === "same" && got.headers.authorization === own.authorization && got.version === "2") good++;
    }
    check("300 different headers", good === 300, good);

    // What is urgent comes before what is not.
    const slow = ask(s, { ":path": "/bytes/30000000", priority: "u=6" });
    await sleep(30);
    const quick = ask(s, { ":path": "/bytes/300000", priority: "u=1" });
    const [a, b] = [await slow, await quick];
    check("an urgent one overtakes", b.last < a.last && a.body.length === 30000000 && b.body.length === 300000, [a.last - b.last]);

    // Pings while something is going on.
    let pongs = 0;
    for (let i = 0; i < 9; i++) s.ping((e, ms) => { if (!e) pongs++; });
    r = await ask(s, { ":path": "/wait/50" });
    check("pings", pongs === 9 && r.body.toString() === "waited\n", pongs);

    // Taken back at once, before the handler runs, and in the middle of an answer.
    for (let i = 0; i < 60; i++) {
        const q = s.request({ ":path": i % 2 ? "/bytes/3000000" : "/wait/5000" });
        q.on("error", () => { });
        if (i % 3) q.close(http2.constants.NGHTTP2_CANCEL); else setTimeout(() => q.close(http2.constants.NGHTTP2_CANCEL), i);
    }
    await sleep(150);
    r = await ask(s, { ":path": "/work" });
    check("nobody works for what was taken back", JSON.parse(r.body).at_work === 0, r.body.toString());

    r = await ask(s, { ":path": "/lines/20" });
    check("an answer in pieces comes in pieces", r.body.toString().split("\n").length === 21 && r.last - r.first > 40, r.last - r.first);
    r = await ask(s, { ":path": "/broken" });
    check("one that breaks off is an error", r.code === http2.constants.NGHTTP2_INTERNAL_ERROR && r.body.toString() === "some", [r.code, r.body.toString()]);
    r = await ask(s, { ":path": "/echo", ":method": "OPTIONS" });
    check("another method", JSON.parse(r.body).method === "OPTIONS");
    r = await ask(s, { ":path": "/nowhere" });
    check("404", r.head[":status"] === 404);
    r = await ask(s, { ":path": "/../../etc/passwd" });
    check("a path that climbs out", r.head[":status"] === 400, r.head);
    s.close();
    await new Promise(done => s.on("close", done));
    check("an end in good order", true);
    console.log(`node: ${right} of ${all} right`);
    process.exit(0);
})().catch(e => { console.log("wrong:", e); console.log(`node: ${right} of ${all + 1} right`); process.exit(1); });
