"use strict";
const bench = require("./bench.js");

function fib(n) {
    if (n < 2) return n;
    return fib(n - 1) + fib(n - 2);
}

bench.finish(fib(bench.size(32)));
