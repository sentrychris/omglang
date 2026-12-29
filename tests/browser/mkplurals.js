// Writes tools/browser/intl/plural_data.omg: which form of a word goes with a number, in the languages of which
// data.omg has nothing else.
//
//     node tests/browser/mkplurals.js FOLDER > tools/browser/intl/plural_data.omg
//
// FOLDER is supplemental/ of the npm package cldr-core@48.2.0 (see mkintl.js, which writes the same rules for the
// languages of Chromium into data.omg). Languages with the same rules stand together.
"use strict";
const fs = require("fs"), path = require("path");
const read = name => JSON.parse(fs.readFileSync(path.join(process.argv[2], name + ".json"), "utf8")).supplemental;
const FORMS = ["zero", "one", "two", "few", "many"], OLD = ["jw", "mo", "sh", "tl", "und"];
const cardinal = read("plurals")["plurals-type-cardinal"], ordinal = read("ordinals")["plurals-type-ordinal"], pairs = read("pluralRanges").plurals;
const together = (all, text) => {
    const out = {};
    for (const l in all) if (!OLD.includes(l)) (out[text(all[l])] ??= []).push(l);
    return Object.entries(out).map(([t, l]) => `    [${t}, "${l.join(" ")}"]`).join(",\n");
};
const rules = o => "[" + FORMS.map(f => JSON.stringify((o["pluralRule-count-" + f] ?? "").replace(/@.*/, "").trim())).join(", ") + "]";
const ranges = o => "[" + Object.entries(o).map(([k, v]) => JSON.stringify(k.replace(/pluralRange-start-(\w+)-end-(\w+)/, "$1 $2") + " " + v)).join(", ") + "]";
process.stdout.write(`;;;omg

# tools/browser/intl/plural_data.omg
#
# Which form of a word goes with a number, from Unicode's Common Locale Data Repository (CLDR) 48.2: the rules for
# "zero", "one", "two", "few" and "many" with the languages that have them. The licence is in ../LICENSE-unicode.txt.
#
# Written by tests/browser/mkplurals.js: do not edit, run that again.

# 1 day, 2 days
alloc plural := [
${together(cardinal, rules)}
]

# 1st, 2nd
alloc ordinal := [
${together(Object.fromEntries(Object.entries(ordinal).filter(([l]) => l in cardinal)), rules)}
]

# 1 to 2 days: "one two other"
alloc ranges := [
${together(pairs, ranges)}
]
`);
