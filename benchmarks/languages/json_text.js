"use strict";
const bench = require("./bench.js");

function run(n) {
    const rows = [];
    for (let i = 0; i < n; i++) rows.push({ id: i, name: `item ${i}`, tags: ["a", "b\n"], price: i + 0.5, ok: i % 3 === 0 });
    const text = JSON.stringify(rows);
    const back = JSON.parse(text);
    let sum = 0;
    for (const r of back) sum += r.id + r.name.length + r.tags.length;
    return `${text.length} ${sum}`;
}

bench.finish(run(bench.size(15000)));
