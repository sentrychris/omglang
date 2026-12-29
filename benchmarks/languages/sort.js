"use strict";
const bench = require("./bench.js");

function run(n) {
    const xs = [];
    let x = 42;
    for (let i = 0; i < n; i++) {
        x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff;
        xs.push(x);
    }
    xs.sort((a, b) => a - b);
    let sum = 0;
    for (let i = 0; i < n; i++) {
        if (i > 0 && xs[i - 1] > xs[i]) return "not sorted";
        sum = (sum * 31 + xs[i]) % 4294967296;
    }
    return sum;
}

bench.finish(run(bench.size(300000)));
