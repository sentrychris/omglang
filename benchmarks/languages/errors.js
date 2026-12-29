"use strict";
const bench = require("./bench.js");

function inner(i) {
    if (i % 3 === 0) throw new Error("RuntimeError: no");
    return i;
}

function middle(i) {
    const label = "turn " + i;
    return inner(i) + label.length;
}

function run(n) {
    let good = 0;
    let bad = 0;
    for (let i = 0; i < n; i++) {
        try {
            good += middle(i);
        } catch (err) {
            bad += err.message.length;
        }
    }
    return `${good} ${bad}`;
}

bench.finish(run(bench.size(400000)));
