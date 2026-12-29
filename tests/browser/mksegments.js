// Writes what the browser needs for finding characters, words and sentences (Intl.Segmenter):
//
//     node tests/browser/mksegments.js FOLDER tools/browser/intl/segment_data.omg tools/draw/fonts/words-web.data
//
// FOLDER has these files, of Unicode 17 and of the copy of ICU 78.2 in Chromium (its rules and lists are not
// quite those of ICU; its README.chromium says what differs):
//
//     base=https://www.unicode.org/Public/17.0.0/ucd
//     for f in Scripts.txt PropList.txt DerivedCoreProperties.txt LineBreak.txt emoji/emoji-data.txt UnicodeData.txt \
//         auxiliary/GraphemeBreakProperty.txt auxiliary/WordBreakProperty.txt auxiliary/SentenceBreakProperty.txt; do curl -O $base/$f; done
//     base=https://chromium.googlesource.com/chromium/deps/icu/+/a5e4892463cf0a74ad82131b0285ad3eb8b218f1/source/data/brkitr
//     for f in rules/char rules/word rules/sent rules/sent_el dictionaries/cjdict dictionaries/khmerdict dictionaries/laodict; do
//         curl "$base/$f.txt?format=TEXT" | base64 -d > $(basename $f).txt; done
//
// The rules of ICU are patterns like regular expressions. Here they become machines, as ICU does it
// (its rbbitblb.cpp): a table that says for each state and each class of characters which state is next.
//
// segment_data.omg: "classes" says for all characters which class they have: rows of [how many less one,
// class], numbers seven bits at a time. MACHINES are, for each kind of piece: which column of the
// table a class has, the table row by row, what a state accepts (0 nothing, 1 the end of a piece, 2 + n
// a piece that has the status n * 100: from 100 on it is a word).
//
// words-web.data: the words of Chinese and Japanese and how rare they are, and those of Lao and Khmer. (The
// ones of Thai and Burmese are in words.data beside it, written by tools/draw/make_words.omg.) Behind a line
// "OMGWW1 ..." with numbers come its parts, each packed with Brotli:
//     WORDS NEW A B C              Chinese and Japanese: how many words, and the sizes of
//                                  NEW: the second part when it is unpacked; A B C: the three parts, packed
//     FIRST START SIZE PACKED      Lao, and the same of Khmer
// The first list is sorted; each word begins as the one before it does. Its parts are: for each word a byte with
// how many characters it shares with the one before (times 16) and how many are new; the new ones, two bytes
// each; for each word its cost. The other two are graphs, see tools/draw/make_words.omg.
// words-web-LICENSE.txt has what the authors of the lists want to have said.
"use strict";
const fs = require("fs"), path = require("path"), zlib = require("zlib"), Q = zlib.constants;
const [, , folder, target, list] = process.argv;
const read = name => fs.readFileSync(path.join(folder, name), "utf8").replace(/^\ufeff/, "");
const SIZE = 0x110002, EOF = 0x110000, BOF = 0x110001;      // two that are no characters: the end and the start of a text

// --- what characters are ----------------------------------------------------------------------------

const properties = {};          // {"word_break=aletter": a byte for each character}
const none = () => new Uint8Array(SIZE);
const add = (name, from, to) => { (properties[name] ??= none()).fill(1, from, to + 1) };
const squeeze = s => s.toLowerCase().replace(/[\s_-]/g, "");
function rows(name, use) {
    for (const line of read(name).split("\n")) {
        const l = line.split("#")[0].split(";").map(s => s.trim());
        if (l.length < 2) continue;
        const [from, to] = l[0].split("..").map(s => parseInt(s, 16));
        use(from, to ?? from, l);
    }
}
rows("Scripts.txt", (a, b, l) => add(squeeze(l[1]), a, b));
rows("PropList.txt", (a, b, l) => l[1] == "Ideographic" && add("ideographic", a, b));
rows("DerivedCoreProperties.txt", (a, b, l) => l[1] == "InCB" && add("incb=" + squeeze(l[2]), a, b));
rows("LineBreak.txt", (a, b, l) => l[1] == "SA" && add("linebreak=complexcontext", a, b));
rows("emoji-data.txt", (a, b, l) => l[1] == "Extended_Pictographic" && (add("extendedpictographic", a, b), add("extpict", a, b)));
rows("GraphemeBreakProperty.txt", (a, b, l) => add("graphemeclusterbreak=" + squeeze(l[1]), a, b));
rows("WordBreakProperty.txt", (a, b, l) => add("wordbreak=" + squeeze(l[1]), a, b));
rows("SentenceBreakProperty.txt", (a, b, l) => add("sentencebreak=" + squeeze(l[1]), a, b));
rows("UnicodeData.txt", (a, b, l) => l[2][0] == "M" && add("m", a, a));
const together = (a, b, f) => a.map((x, i) => f(x, b[i]));

// --- reading the rules --------------------------------------------------------------------------------

// A rule is a tree: {set}, {seq: [...]}, {or: [...]}, {some: tree, least}, {maybe: tree}
function rules_of(name) {
    const text = read(name).split("\n").map(l => l.replace(/#.*/, "")).join("\n");
    const names = {}, rules = [];
    for (let statement of text.split(";")) {
        statement = statement.trim();
        if (!statement || statement.startsWith("!!")) continue;
        // `^A* B B / B;` says once more what `^A* B B;` says
        if (statement.includes("/")) continue;
        const m = /^\$(\w+)\s*=([^]*)$/.exec(statement);
        if (m) { names[m[1]] = parse(m[2], names).tree; continue; }
        const alone = statement[0] == "^", r = parse(alone ? statement.slice(1) : statement, names);
        rules.push({ tree: r.tree, status: r.status, alone });
    }
    return { rules, names };
}
function parse(s, names) {
    let i = 0, status = 0;
    const blank = () => { while (/\s/.test(s[i] ?? "")) i++ };
    const name = () => { const m = /^\$(\w+)/.exec(s.slice(i)); i += m[0].length; if (!names[m[1]]) throw Error("no " + m[1]); return names[m[1]] };
    function set() {            // behind "["
        let all = none(), op = "", not = false;
        const join = x => { all = op == "-" ? together(all, x, (a, b) => a & ~b & 1) : op == "&" ? together(all, x, (a, b) => a & b) : together(all, x, (a, b) => a | b); op = "" };
        const property = text => { const p = properties[squeeze(text)]; if (!p) throw Error("no property " + text); return p };
        blank(); if (s[i] == "^") { not = true; i++ }
        for (;;) {
            blank();
            const rest = s.slice(i);
            let m;
            if (s[i] == "]") { i++; break }
            if (m = /^\[:([^:]*):\]/.exec(rest) ?? /^\\p\{([^}]*)\}/.exec(rest)) { i += m[0].length; join(property(m[1])) }
            else if (s[i] == "[") { i++; join(set()) }
            else if (s[i] == "$") join(name().set);
            else if (s[i] == "-" || s[i] == "&") op = s[i++];
            else if (m = /^\{(bof|eof)\}/.exec(rest)) { i += m[0].length; const x = none(); x[m[1] == "bof" ? BOF : EOF] = 1; join(x) }
            else if (rest[0] == "\\" && rest[1] == ":") { i += 2; const x = none(); x[58] = 1; join(x) }
            else if (m = /^\\u([0-9a-fA-F]{4})(?:-\\u([0-9a-fA-F]{4}))?/.exec(rest)) { i += m[0].length; const x = none(), a = parseInt(m[1], 16); x.fill(1, a, (m[2] ? parseInt(m[2], 16) : a) + 1); join(x) }
            else throw Error("in a set: " + rest);
        }
        if (not) { all = all.map(x => x ^ 1); all[EOF] = all[BOF] = 0 }
        return all;
    }
    function one() {
        blank();
        let tree;
        if (s[i] == "[") {
            if (s.startsWith("[:", i)) { const m = /^\[:([^:]*):\]/.exec(s.slice(i)); i += m[0].length; const p = properties[squeeze(m[1])]; if (!p) throw Error("no " + m[1]); tree = { set: p } }
            else { i++; tree = { set: set() } }
        } else if (s[i] == "(") { i++; tree = either(); blank(); if (s[i++] != ")") throw Error("no ) in " + s) }
        else if (s[i] == "$") tree = name();
        else if (s[i] == ".") { i++; const all = none().fill(1); all[EOF] = all[BOF] = 0; tree = { set: all } }
        else throw Error("what is " + s.slice(i));
        for (;;) {
            blank();
            if (s[i] == "*") tree = { some: tree, least: 0 }; else if (s[i] == "+") tree = { some: tree, least: 1 }; else if (s[i] == "?") tree = { maybe: tree }; else return tree;
            i++;
        }
    }
    function row() { const seq = []; for (;;) { blank(); if (i == s.length || s[i] == "|" || s[i] == ")" || s[i] == "{") return seq.length == 1 ? seq[0] : { seq }; seq.push(one()) } }
    function either() { const or = [row()]; for (;;) { blank(); if (s[i] != "|") return or.length == 1 ? or[0] : { or }; i++; or.push(row()) } }
    const tree = either();
    blank();
    const m = /^\{(\d+)\}\s*$/.exec(s.slice(i));
    if (m) status = +m[1]; else if (i < s.length) throw Error("left: " + s.slice(i));
    return { tree, status };
}

// --- machines -----------------------------------------------------------------------------------------

const kinds = { grapheme: rules_of("char.txt"), word: rules_of("word.txt"), sentence: rules_of("sent.txt"), "sentence el": rules_of("sent_el.txt") };
// What the dictionaries want to know: which one is asked, and which characters are marks.
const complex = properties["linebreak=complexcontext"], cj = together(together(properties.han, properties.hiragana, (a, b) => a | b), properties.katakana, (a, b) => a | b);
for (const c of [0x30FC, 0xFF70, 0xFF9E, 0xFF9F]) cj[c] = 1;
const dictionary = kinds.word.names.dictionary.set;
const books = [cj, ...["thai", "lao", "khmer", "myanmar"].map(s => together(properties[s], complex, (a, b) => a & b))];

// All sets that the rules name, and what characters are for them: a class for each mixture.
const sets = [], places = new Map();
const number = set => { const key = Buffer.from(set).toString("latin1"); if (!places.has(key)) { places.set(key, sets.length); sets.push(set) } return places.get(key) };
(function each(t) {
    if (Array.isArray(t)) t.forEach(each); else if (t.set) t.number = number(t.set); else if (t.seq || t.or) each(t.seq || t.or); else if (t.some || t.maybe) each(t.some || t.maybe);
})(Object.values(kinds).flatMap(k => k.rules.map(r => r.tree)));
const parts = [...sets, dictionary, ...books, together(properties.m, complex, (a, b) => a & b)];
const mixture = new Map(), class_of = new Uint8Array(SIZE), example = [];
for (let c = 0; c < SIZE; c++) {
    let key = "";
    for (const p of parts) key += p[c];
    if (!mixture.has(key)) { mixture.set(key, example.length); example.push(c) }
    class_of[c] = mixture.get(key);
}
if (example.length > 255) throw Error("too many classes");

function machine({ rules }) {
    const leaves = [];          // {number of the set, follow: which leaves may come next}
    const union = l => [...new Set(l.flat())];
    function walk(t) {          // {empty, first, last}
        if (t.set) { const n = leaves.length; leaves.push({ set: t.set, follow: new Set }); return { empty: false, first: [n], last: [n] } }
        if (t.or) { const l = t.or.map(walk); return { empty: l.some(x => x.empty), first: union(l.map(x => x.first)), last: union(l.map(x => x.last)) } }
        if (t.maybe) return { ...walk(t.maybe), empty: true };
        if (t.some) { const x = walk(t.some); for (const a of x.last) for (const b of x.first) leaves[a].follow.add(b); return { ...x, empty: x.empty || !t.least } }
        let all = { empty: true, first: [], last: [] };
        for (const p of t.seq) {
            const x = walk(p);
            for (const a of all.last) for (const b of x.first) leaves[a].follow.add(b);
            all = { empty: all.empty && x.empty, first: all.empty ? union([all.first, x.first]) : all.first, last: x.empty ? union([all.last, x.last]) : x.last };
        }
        return all;
    }
    const starts = [], chained = [];
    for (const r of rules) {
        const x = walk(r.tree), end = leaves.length;
        leaves.push({ end: true, status: r.status, follow: new Set });
        for (const a of x.last) leaves[a].follow.add(end);
        if (x.empty) x.first = [...x.first, end];
        starts.push(...x.first);
        if (!r.alone) chained.push(...x.first);
    }
    // "!!chain": where one rule ends, another one may go on that begins with the same character
    const before = leaves.map(l => [...l.follow]);
    // Each leaf stands for one class at a time from here on, as ICU has it: [leaf, class]
    const follow = (n, k) => {
        const out = new Set(leaves[n].follow);
        if (before[n].some(m => leaves[m].end)) for (const m of chained) if (leaves[m].set?.[example[k]]) for (const x of leaves[m].follow) out.add(x);
        return out;
    };
    const states = [[]], known = new Map([["", 0]]), next = [], bof = class_of[BOF];
    const state = l => { l = [...l].sort((a, b) => a - b); const key = l.join(); if (!known.has(key)) { known.set(key, states.length); states.push(l) } return known.get(key) };
    // The first state has read the sign for the start of a text already, where the rules know it.
    const start = new Set(starts);
    let from_start = false;
    for (const n of starts) if (leaves[n].set?.[BOF]) { from_start = true; for (const x of follow(n, bof)) start.add(x) }
    state(start);
    for (let s = 0; s < states.length; s++) next.push(example.map((c, k) => state(new Set(states[s].filter(n => leaves[n].set?.[c]).flatMap(n => [...follow(n, k)])))));
    const accepts = states.map(l => { const e = l.filter(n => leaves[n].end); return e.length ? 1 + Math.max(...e.map(n => leaves[n].status)) / 100 : 0 });
    // the same machine with as few states and columns as possible
    let group = accepts.slice();
    for (let count = 0; ;) {
        const seen = new Map();
        group = states.map((_, s) => { const key = group[s] + ":" + next[s].map(n => group[n]).join(); if (!seen.has(key)) seen.set(key, seen.size); return seen.get(key) });
        if (seen.size == count) break;
        count = seen.size;
    }
    const first = []; group.forEach((g, s) => first[g] ??= s);
    const columns = new Map(), column = example.map((_, k) => { const key = first.map(s => group[next[s][k]]).join(); if (!columns.has(key)) columns.set(key, columns.size); return columns.get(key) });
    const which = [...columns.values()].map(v => column.indexOf(v));
    return { start: group[1], stop: group[0], width: which.length, column, next: first.flatMap(s => which.map(k => group[next[s][k]])), accepts: first.map(s => accepts[s]) };
}
const machines = Object.fromEntries(Object.entries(kinds).map(([k, v]) => [k, machine(v)]));

// --- writing ------------------------------------------------------------------------------------------

const pack = b => zlib.brotliCompressSync(Buffer.from(b), { params: { [Q.BROTLI_PARAM_QUALITY]: 11, [Q.BROTLI_PARAM_LGWIN]: 24, [Q.BROTLI_PARAM_SIZE_HINT]: b.length } });
const packed = b => `[${b.length}, "${pack(b).toString("base64")}"]`;
const runs = [];
const put = n => { for (; n > 127; n >>= 7) runs.push(n & 127 | 128); runs.push(n) };
for (let c = 0; c < EOF;) { const from = c; while (c < EOF && class_of[c] == class_of[from]) c++; put(c - from - 1); put(class_of[from]) }
const flags = s => `[${example.map((c, k) => k).filter(k => s[example[k]]).join(", ")}]`;
fs.writeFileSync(target, `;;;omg

# tools/browser/intl/segment_data.omg
#
# Where characters, words and sentences end: the rules of ICU 78.2 with the characters of Unicode 17,
# for segments.omg. The licence is in ../LICENSE-unicode.txt.
#
# Written by tests/browser/mksegments.js, which says what is in the tables: do not edit, run that
# again. Each table is packed with Brotli, and written as Base64 behind its length.

alloc CLASSES := ${packed(runs)}

# The class of the end of a text, and the classes for which there are lists of words: of Chinese and
# Japanese, Thai, Lao, Khmer, Burmese; of all that such lists are for; of marks in the last four.
alloc END := ${class_of[EOF]}
alloc BOOKS := [${books.map(flags).join(", ")}]
alloc LOOKED_UP := ${flags(dictionary)}
alloc MARKS := ${flags(parts[parts.length - 1])}

# {start: the first state, stop: the one that ends it, width: how many columns, column: of each class,
# next: the table, accepts: what each state has found}
alloc MACHINES := {
${Object.entries(machines).map(([k, m]) => `    "${k}": {start: ${m.start}, stop: ${m.stop}, width: ${m.width},\n        column: ${packed(m.column)},\n        next: ${packed(m.next)},\n        accepts: ${packed(m.accepts)}}`).join(",\n")}
}
`);

const words = read("cjdict.txt").split("\n").map(l => l.trim()).filter(l => l && l[0] != "#").map(l => l.split(/\s+/)).map(([w, cost]) => [[...w].map(c => c.codePointAt(0)), +cost]);
words.sort(([a], [b]) => { for (let i = 0; ; i++) { if (i == a.length || i == b.length) return a.length - b.length; if (a[i] != b[i]) return a[i] - b[i] } });
const shares = [], fresh = [], costs = [];
let last = [];
for (const [w, cost] of words) {
    let k = 0;
    while (k < last.length && k < w.length && w[k] == last[k]) k++;
    if (w.length - k > 15) throw Error("a long word");
    k = Math.min(k, 15);
    if (w.length - k > 15 || w.some(c => c > 0xFFFF) || !(cost >= 0 && cost < 256)) throw Error("cannot be written: " + w);
    shares.push(k << 4 | w.length - k); for (const c of w.slice(k)) fresh.push(c >> 8, c & 255); costs.push(cost);
    last = w;
}
const parts_of = [shares, fresh, costs].map(pack), numbers = [words.length, fresh.length, ...parts_of.map(b => b.length)];
const heads = [["cjdict.txt", "Chinese and Japanese"]];

// The smallest graph in which each word is a way from the start (see tools/draw/make_words.omg)
function graph(name, first) {
    const top = { next: new Map(), word: false };
    let left = 0;
    for (const line of read(name).split("\n")) {
        const w = line.trim();
        if (!w || w[0] == "#") continue;
        const l = [...w].map(c => c.codePointAt(0) - first);
        if (l.some(c => c < 0 || c > 127)) { left++; continue }
        let at = top;
        for (const c of l) { if (!at.next.has(c)) at.next.set(c, { next: new Map(), word: false }); at = at.next.get(c) }
        at.word = true;
    }
    // places are alike when the same letters lead from them to places that are alike
    const ways = [0, 0, 0, 0], known = new Map();
    function place(at) {        // the number of its first way, 0 when none leads on
        if (!at.next.size) return 0;
        const l = [...at.next].sort((a, b) => a[0] - b[0]).map(([c, to]) => [c, place(to) * 2 + to.word]), key = l.join();
        if (!known.has(key)) {
            known.set(key, ways.length / 4);
            l.forEach(([c, to], i) => ways.push(c | (i == l.length - 1 ? 128 : 0), to & 255, to >> 8 & 255, to >> 16));
        }
        return known.get(key);
    }
    const start = place(top), b = pack(ways);
    if (start > 0x7FFFFF) throw Error("too large");
    numbers.push(first, start, ways.length, b.length);
    parts_of.push(b);
    console.error(`${name}: ${ways.length} bytes, packed ${b.length}, left out ${left}`);
}
graph("laodict.txt", 0xE80); heads.push(["laodict.txt", "Lao"]);
graph("khmerdict.txt", 0x1780); heads.push(["khmerdict.txt", "Khmer"]);
fs.writeFileSync(list, Buffer.concat([Buffer.from(`OMGWW1 ${numbers.join(" ")}\n`), ...parts_of]));
fs.writeFileSync(list.replace(".data", "-LICENSE.txt"), `words-web.data in this folder is made from three files of the copy of ICU in Chromium
(https://chromium.googlesource.com/chromium/deps/icu/, version 78.2). This stands at the head of each.

` + heads.map(([name, what]) => `--- ${name}: ${what} ---\n\n` + read(name).split("\n").filter(l => /^\s*#/.test(l)).map(l => l.trim().replace(/^#\s?/, "").trimEnd()).join("\n").trim() + "\n").join("\n"));
console.error(`${example.length} classes, ${runs.length} bytes of runs; ${Object.entries(machines).map(([k, m]) => `${k}: ${m.accepts.length} states, ${m.width} columns`).join("; ")}; ${words.length} words, ${fs.statSync(list).size} bytes`);
