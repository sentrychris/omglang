"use strict";
const bench = require("./bench.js");

function make(n, seed) {
    const rows = [];
    for (let i = 0; i < n; i++) {
        const row = [];
        for (let j = 0; j < n; j++) row.push((i * seed + j) % 10);
        rows.push(row);
    }
    return rows;
}

function multiply(a, b, n) {
    const out = [];
    for (let i = 0; i < n; i++) {
        const ai = a[i];
        const row = [];
        for (let j = 0; j < n; j++) {
            let sum = 0;
            for (let k = 0; k < n; k++) sum += ai[k] * b[k][j];
            row.push(sum);
        }
        out.push(row);
    }
    return out;
}

const n = bench.size(250);
const m = multiply(make(n, 3), make(n, 7), n);
let t = 0;
for (let i = 0; i < n; i++) t += m[i][i];
bench.finish(t.toFixed(1));
