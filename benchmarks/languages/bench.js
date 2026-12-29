// What the JavaScript programs share: see ../lib/bench.omg.
"use strict";
const fs = require("fs");

exports.size = (fallback) => (process.argv.length > 2 ? Number(process.argv[2]) : fallback);

exports.finish = (answer) => {
    console.log(String(answer));
    const path = process.env.OMG_BENCH_RSS;
    if (!path || !fs.existsSync("/proc/self/status")) return;
    const found = /VmHWM:\s*(\d+)/.exec(fs.readFileSync("/proc/self/status", "utf8"));
    fs.writeFileSync(path, found[1]);
};
