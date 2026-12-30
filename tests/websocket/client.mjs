// Node's own WebSocket, and that of a browser, against tests/websocket/echo.omg: client.mjs ADDRESS.
export async function talk(address, say) {
    const open = protocols => new Promise((done, failed) => {
        const w = new WebSocket(address, protocols);
        w.binaryType = "arraybuffer";
        w.onopen = () => done(w);
        w.onerror = () => failed(new Error("no connection"));
    });
    const next = w => new Promise(done => { w.onmessage = e => done(e.data); w.onclose = e => done(`closed ${e.code} ${e.reason} ${e.wasClean}`); });
    let w = await open(["news", "chat"]);
    say(`open ${w.protocol} ${w.extensions}`);
    let wrong = 0;
    for (const n of [0, 1, 125, 126, 5000, 65535, 65536, 300000]) {
        const text = "häßlich 😀 and more of the same. ".repeat(n / 30 + 1).slice(0, n).toWellFormed();
        w.send(text);
        if (await next(w) !== text) wrong++;
        const bytes = new Uint8Array(n).map((_, i) => i * 7 + (i >> 8));
        w.send(bytes);
        const back = new Uint8Array(await next(w));
        if (back.length !== n || back.some((b, i) => b !== bytes[i])) wrong++;
    }
    say(`${wrong} wrong`);
    w.send("close me");
    say(await next(w));
    w = await open([]);
    w.close(4002, "tschüß");
    say(await next(w));
    try { await open(["no-such-thing"]); say("open"); } catch (e) { say(e.message); }
}

if (typeof process !== "undefined") await talk(process.argv[2], console.log);
