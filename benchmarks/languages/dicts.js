"use strict";
const bench = require("./bench.js");

function run(n) {
    const counts = new Map();
    let x = 12345;
    for (let i = 0; i < n; i++) {
        x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff;
        const key = "w" + (x % 50021);
        const had = counts.get(key);
        counts.set(key, had === undefined ? 1 : had + 1);
    }
    let most = 0;
    for (const v of counts.values()) if (v > most) most = v;
    const before = counts.size;
    for (let i = 0; i < 2000; i++) counts.delete("w" + i);
    return `${before} ${counts.size} ${most}`;
}

bench.finish(run(bench.size(1500000)));
