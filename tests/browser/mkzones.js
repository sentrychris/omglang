// Writes tools/browser/intl/zone_data.omg: the clocks of the world, now and in the past.
//
//     node tests/browser/mkzones.js FILE FOLDER > tools/browser/intl/zone_data.omg
//
// FILE is zoneinfo64.txt of ICU: the time zone database of the IANA as Chromium has it. It is
// source/data/misc/zoneinfo64.txt of chromium/deps/icu (chromium.googlesource.com). ICU says for
// each moment what of a clock is summer time, which the files of the database do not. FOLDER has the
// package bcp47 of Unicode's CLDR in a folder of that name, as for mkintl.js.
//
// What it writes is a text, packed with Brotli and written as Base64. A line for each zone, with
// tabs in between:
//
//     its name
//     its kinds of time: seconds ahead of UTC without summer time, seconds of summer time, ...
//     for each change the number of the kind that begins, one character of 0-9a-z. Before the
//         first change is kind 0
//     when they are: the first in seconds since 1970, the others in seconds since the one before,
//         both divided by 900, or not when an "s" follows
//     from when there is a rule: the first year, and the rule as in ICU's SimpleTimeZone: month from
//         0, day, weekday, seconds and clock (0: the one on the wall, 1: without summer time, 2: UTC)
//         of the beginning of summer time, the same of its end, and its seconds
//
// Then "= the name of a zone in the lines before", "its name for scripts" (Unicode keeps the names
// that it once gave: Asia/Calcutta), and all other names, with tabs.
"use strict";
const fs = require("fs"), zlib = require("zlib"), path = require("path");
const text = fs.readFileSync(process.argv[2], "utf8"), version = /tz version:\s*(\S+)/.exec(text)[1];
const zones = [], rules = {};
for (const m of text.matchAll(/\/\* (\S+) \*\/ :(int|table) \{([\s\S]*?)\} \/\/Z#(\d+)/g)) zones[+m[4]] = { id: m[1], table: m[2] == "table", body: m[3] };
for (const m of text.slice(text.indexOf("Rules {")).matchAll(/(\S+):intvector \{([^}]*)\} \/\/_#/g)) rules[m[1]] = numbers(m[2]);

function numbers(list) { return list.trim() ? list.split(",").map(Number) : []; }
function field(body, name) { const m = new RegExp(name + ":(?:intvector|bin|int) \\{([^}]*)\\}").exec(body); return m ? m[1] : ""; }
function wide(list) { const v = numbers(list), out = []; for (let i = 0; i < v.length; i += 2) out.push(Number((BigInt(v[i]) << 32n) | BigInt(v[i + 1] >>> 0))); return out; }

const lines = [], names = new Map();
for (const z of zones) {
    if (!z.table) continue;
    const b = z.body, times = [...wide(field(b, "transPre32")), ...numbers(field(b, "trans")), ...wide(field(b, "transPost32"))];
    const kinds = numbers(field(b, "typeOffsets")), which = (/"([^"]*)"/.exec(field(b, "typeMap")) || ["", ""])[1].match(/../g) || [];
    if (which.length != times.length || kinds.length / 2 > 36) throw new Error("what is " + z.id + "?");
    const rule = /finalRule \{ "([^"]*)" \}/.exec(b);
    if (rule && !(+field(b, "finalRaw") == kinds[2 * parseInt(which[which.length - 1], 16)])) throw new Error("another clock in " + z.id);
    let last = 0;
    lines.push([z.id, kinds.join(" "), which.map(x => parseInt(x, 16).toString(36)).join(""), times.map(t => { const d = t - last; last = t; return d % 900 ? d + "s" : d / 900; }).join(" "), rule ? [+field(b, "finalYear"), ...rules[rule[1]]].join(" ") : ""].join("\t"));
}

// Unicode's names, and which of the others are the same
const said = JSON.parse(fs.readFileSync(path.join(process.argv[3], "bcp47/bcp47/timezone.json"), "utf8")).keyword.u.tz, first = {};
for (const t in said) if (said[t]._alias && !said[t]._preferred) for (const a of said[t]._alias.split(" ")) first[a] = said[t]._alias.split(" ")[0];
const place = z => z.table ? z : place(zones[+z.body]);
for (const z of zones) if (z.id != "Etc/Unknown") {
    const own = first[z.id] || first[place(z).id] || place(z).id;
    if (!names.has(own)) names.set(own, [place(z).id]);
    if (z.id != own) names.get(own).push(z.id);
}
for (const [own, [at, ...others]] of names) lines.push(["= " + at, own, ...others].join("\t"));

const Q = zlib.constants, plain = Buffer.from(lines.join("\n")), packed = zlib.brotliCompressSync(plain, { params: { [Q.BROTLI_PARAM_QUALITY]: 11, [Q.BROTLI_PARAM_LGWIN]: 24, [Q.BROTLI_PARAM_SIZE_HINT]: plain.length } });
process.stdout.write(`;;;omg

# tools/browser/intl/zone_data.omg
#
# The clocks of the world: the time zone database of the IANA, release ${version}, which is in the
# public domain, as ICU has it.
#
# Written by tests/browser/mkzones.js, which says what the text is like: do not edit, run that
# again. It is packed with Brotli, and written as Base64 behind its length.

alloc VERSION := "${version}"
alloc PACKED := [${plain.length}, "${packed.toString("base64")}"]
`);
console.error(`${lines.length - names.size} zones, ${names.size} names and ${zones.length - names.size} others, ${plain.length} bytes, packed ${packed.length}`);
