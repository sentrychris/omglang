"use strict";
const bench = require("./bench.js");

function make(depth) {
    if (depth === 0) return [null, null];
    return [make(depth - 1), make(depth - 1)];
}

function count(t) {
    if (t[0] === null) return 1;
    return 1 + count(t[0]) + count(t[1]);
}

function run(depth) {
    const keep = make(depth);
    let total = 0;
    for (let i = 0; i < 40; i++) total += count(make(depth - 2));
    return total + count(keep);
}

bench.finish(run(bench.size(17)));
