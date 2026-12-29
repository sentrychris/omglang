"use strict";
const bench = require("./bench.js");

function run(n) {
    const lines = [];
    for (let i = 0; i < n; i++) lines.push(`line ${i}: the quick brown fox, number ${(i * 7) % 1000}`);
    const text = lines.join("\n");
    let words = 0;
    let upper = 0;
    let digits = 0;
    for (const line of text.split("\n")) {
        words += line.split(" ").length;
        const up = line.toUpperCase();
        if (up.endsWith("7")) upper++;
    }
    for (const c of text) if (c >= "0" && c <= "9") digits++;
    return `${text.length} ${words} ${upper} ${digits}`;
}

bench.finish(run(bench.size(40000)));
