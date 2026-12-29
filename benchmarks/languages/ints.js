"use strict";
const bench = require("./bench.js");

// Numbers go beyond 32 bits here, so >> and & will not do.
function longest(n) {
    let best = 0;
    let bestAt = 0;
    for (let start = 1; start < n; start++) {
        let v = start;
        let steps = 0;
        while (v !== 1) {
            if (v % 2 === 0) v = v / 2;
            else v = v * 3 + 1;
            steps++;
        }
        if (steps > best) {
            best = steps;
            bestAt = start;
        }
    }
    return `${bestAt} ${best}`;
}

bench.finish(longest(bench.size(300000)));
