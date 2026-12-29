// Writes tools/browser/intl/order_data.omg: in which order languages have their letters.
//
//     node tests/browser/mkcollate.js FOLDER > tools/browser/intl/order_data.omg
//
// FOLDER is the folder "common" of Unicode's Common Locale Data Repository (CLDR), version 48.2:
//
//     curl -O https://www.unicode.org/Public/cldr/48.2/cldr-common-48.2.zip
//     unzip cldr-common-48.2.zip 'common/collation/*' 'common/uca/*'
//
// The order that all languages begin with is in uca/FractionalUCA.txt, what single ones have
// otherwise are rules in collation/*.xml ("&N<ñ<<<Ñ"). What the rules mean is worked out here and not
// in the browser, as ICU does it (its collationbuilder.cpp), so that the browser only looks up.
//
// Every text becomes a row of elements [primary, secondary, tertiary, case]. In the tables of
// Unicode these have room between them; here they are numbered again, with just as much room as the
// languages need. What is written, and how order.omg reads it:
//
//     a number      seven bits at a time, the lowest first, 128 for "more comes"; one that may be
//                   below zero is doubled, and odd when it is
//     an element    (tertiary * 4 + case) * 2, one more when it has a primary; that (the difference to
//                   the one before), secondary
//     a record      character (difference to the one before, less one), kind, ...
//       kind 4n     n elements
//       kind 1      n, then for each: how many characters come before it, those, how many come behind it,
//                   those, how many elements, those. All that begins with this character
"use strict";
const fs = require("fs"), zlib = require("zlib"), path = require("path");
const from = process.argv[2];
const read = p => fs.readFileSync(path.join(from, p), "utf8");
const nfd = s => s.normalize("NFD"), cps = s => [...s].map(c => c.codePointAt(0)), str = l => String.fromCodePoint(...l);
const COMMON = 5;

// Where Chromium 159 can sort, those whose `new Intl.Collator(TAG).resolvedOptions().locale` is TAG itself.
const LOCALES = `af am ar ar-SA bg bn ca cs da de de-AT el en en-US es et fa fa-AF fi fil fr fr-CA gu he he-IL hi hr hu id id-ID it ja kn ko
lt lv ml mr ms nb nl no pl pt ro ru sk sl sr sr-BA sr-Cyrl sr-Cyrl-BA sr-Cyrl-ME sr-Cyrl-RS sr-Latn sr-Latn-BA sr-Latn-RS sr-ME sr-RS sv sw ta
te th tr uk ur vi zh zh-CN zh-HK zh-Hans zh-Hans-CN zh-Hans-SG zh-Hant zh-Hant-HK zh-Hant-MO zh-Hant-TW zh-MO zh-SG zh-TW`.split(/\s+/);
// What Chromium has beside "standard" and "search", which every language has.
const KINDS = { compat: "ar", emoji: "", eor: "", phonebk: "de", pinyin: "zh", searchjl: "ko", stroke: "zh", trad: "bn es fi kn sv vi", unihan: "ja ko", zhuyin: "zh" };
const LONG = { phonebk: "phonebook", trad: "traditional" };

// --- the order that all begin with ------------------------------------------------------------------

const HAN_ROWS = [[0x4E00, 0x9FFF], [0xFA0E, 0xFA0F], [0xFA11, 0xFA11], [0xFA13, 0xFA14], [0xFA1F, 0xFA1F], [0xFA21, 0xFA21], [0xFA23, 0xFA24], [0xFA27, 0xFA29],
    [0x3400, 0x4DBF], [0x20000, 0x2A6DF], [0x2A700, 0x2B81D], [0x2B820, 0x2CEAD], [0x2CEB0, 0x2EBE0], [0x2EBF0, 0x2EE5D], [0x30000, 0x3134A], [0x31350, 0x33479]];
// Han characters are not in the table: they follow by their number, block by block.
const FIRST_HAN = 0xE0000000;
function han(c) {
    let n = 0;
    for (const [a, b] of HAN_ROWS) { if (c >= a && c <= b) return FIRST_HAN + n + c - a; n += b - a + 1; }
    return 0;
}

const root = new Map();         // text -> elements [p, s, t, c]
const befores = new Map();      // "l|·" -> elements
const primaries = new Set(), starts = [];
const weight = (bytes, wide) => bytes.reduce((a, x, i) => a + parseInt(x, 16) * 256 ** (wide - 1 - i), 0);
// "[2B, 05, 9C]" or "[U+4E00, 10]", "[U+4E36, 70, 05]", which are like that character but for the last weights
const elements = text => [...text.matchAll(/\[([^\]]*)\]/g)].map(m => {
    const l = m[1].split(",").map(x => x.trim().split(" ").filter(x => x)), last = l[l.length - 1].length && l.length > 1 ? parseInt(l[l.length - 1][0], 16) : COMMON;
    if (l.every(x => !x.length)) return null;       // it does not count at all
    if (/^U\+/.test(l[0][0])) return [han(parseInt(l[0][0].slice(2), 16)), l.length > 2 ? weight(l[1], 2) : COMMON << 8, last & 63, last >> 6];
    return [weight(l[0], 4), weight(l[1], 2), l[2].length ? last & 63 : 0, l[2].length ? last >> 6 : 0];
}).filter(e => e);
for (const line of read("uca/FractionalUCA.txt").split("\n")) {
    const m = line.match(/^([0-9A-F][0-9A-F |]*);\s*(\[.*?)\s*(#.*)?$/);
    if (!m) continue;
    const [before, own] = m[1].includes("|") ? m[1].split("|") : ["", m[1]], text = h => str(h.trim().split(" ").filter(x => x).map(x => parseInt(x, 16)));
    const e = elements(m[2]), key = text(own);
    if (!/^\s*\[/.test(m[2])) throw new Error(line);
    e.forEach(x => x[0] && primaries.add(x[0]));
    if (/^FDD1 |^FDD0 /.test(m[1])) starts.push([e[0][0], m[1], m[3]]);
    if (before) befores.set(text(before) + "|" + key, e); else root.set(key, e);
}
const HAN = starts.find(s => s[2].includes("HAN first"))[0], UNASSIGNED = 0xE4000000;

// What a text is in the order of all languages.
const longest = new Map();
for (const key of root.keys()) { const c = String.fromCodePoint(key.codePointAt(0)); longest.set(c, Math.max(longest.get(c) || 0, [...key].length)); }
function base(text, table = root, room = longest) {
    const l = [...nfd(text)], out = [];
    for (let i = 0; i < l.length;) {
        let n = Math.min(room.get(l[i]) || longest.get(l[i]) || 1, l.length - i);
        while (n > 1 && !table.has(l.slice(i, i + n).join("")) && !root.has(l.slice(i, i + n).join(""))) n--;
        const key = l.slice(i, i + n).join("");
        let e = table.get(key) || root.get(key), hidden = i > 0 && befores.get(l[i - 1] + "|" + key);
        if (hidden) e = hidden;
        if (!e) e = [[han(key.codePointAt(0)) || UNASSIGNED + key.codePointAt(0), COMMON << 8, COMMON, 0]];
        out.push(...e); i += n;
    }
    return out.map(x => x.slice());
}
const byPrimary = new Map();    // primary -> its [secondary, tertiary], in order
for (const e of [...root.values(), ...befores.values()]) for (const [p, s, t] of e) { if (!byPrimary.has(p)) byPrimary.set(p, new Set()); byPrimary.get(p).add(s * 64 + t); }
const order = [...primaries].sort((a, b) => a - b);
const before = p => { let lo = 0, hi = order.length; while (lo < hi) { const m = (lo + hi) >> 1; if (order[m] < p) lo = m + 1; else hi = m; } return order[lo - 1]; };

// --- rules ------------------------------------------------------------------------------------------

const NONE = 15, S = COMMON << 8;
const strength = e => Array.isArray(e[0]) ? e[1] : e[0] ? 1 : e[1] ? 2 : e[2] ? 3 : NONE;

const sources = {};
function rules_of(lang, kind) {
    const file = sources[lang] || (sources[lang] = read("collation/" + lang.replace(/-/g, "_") + ".xml").replace(/<!--[^]*?-->/g, ""));
    const all = [...file.matchAll(/<collation ([^>]*)>([^]*?)<\/collation\s*>/g)].map(m => [m[1].match(/type=["']([^"']*)/)[1], m[1], m[2]]);
    const found = all.filter(([k, a]) => (k == kind || k == LONG[kind]) && !/alt=["']proposed/.test(a));
    if (!found.length) return null;
    const chosen = found.find(([, a]) => /alt=["']short/.test(a)) || found[0];
    return [...chosen[2].matchAll(/<cr>\s*<!\[CDATA\[([^]*?)\]\]>\s*<\/cr\s*>/g)].map(m => m[1]).join("\n");
}

// "&N<ñ" as [["&", ...], ["<", ...]], with what is imported in its place.
function parsed(text, settings) {
    const out = [], l = [...text];
    let i = 0;
    const blank = () => { for (;;) { while (i < l.length && /[\s\u200e\u200f]/u.test(l[i])) i++; if (l[i] == "#") while (i < l.length && l[i] != "\n") i++; else return; } };
    const word = () => {
        let s = "";
        for (;;) {
            blank();
            if (i >= l.length || /[&<=\[\/|]/.test(l[i])) return s;
            if (l[i] == "'") {
                if (l[i + 1] == "'") { s += "'"; i += 2; continue; }
                for (i++; l[i] != "'" || l[i + 1] == "'"; i++) { if (l[i] == "'") { s += "'"; i++; } else if (l[i] == "\\") { s += escaped(); i--; } else s += l[i]; }
                i++;
            } else if (l[i] == "\\") s += escaped();
            else s += l[i++];
        }
    };
    const escaped = () => { const m = l.slice(i, i + 10).join("").match(/^\\u([0-9A-Fa-f]{4})|^\\U([0-9A-Fa-f]{8})/); if (m) { i += m[0].length; return String.fromCodePoint(parseInt(m[1] || m[2], 16)); } i += 2; return l[i - 1]; };
    const bracket = () => { let depth = 0, s = ""; do { if (l[i] == "[") depth++; if (l[i] == "]") depth--; s += l[i++]; } while (depth); return s.slice(1, -1).replace(/\s+/g, " ").trim(); };
    for (;;) {
        blank();
        if (i >= l.length) return out;
        if (l[i] == "[") {
            const said = bracket(), m = said.match(/^import (\S+?)-u-co-(\S+)$|^import (\S+)$/);
            // Chromium leaves out the order of all Han characters by radicals
            if (m && m[2] == "private-unihan") continue;
            if (m) out.push(...parsed(rules_of(m[3] || (m[1] == "und" ? "root" : m[1]), m[2] || "standard"), settings));
            else settings.push(said);
        } else if (l[i] == "&") {
            i++; blank();
            let level = 0, m;
            if (l[i] == "[") { const at = i, said = bracket(); if ((m = said.match(/^before ([123])$/))) { level = +m[1]; blank(); } else i = at; }
            if (l[i] == "[") out.push(["&", level, "", bracket()]); else out.push(["&", level, word()]);
        } else {
            let n = 0;
            if (l[i] == "=") { i++; n = NONE; } else while (l[i] == "<") { i++; n++; }
            if (!n) throw new Error("a rule with " + l.slice(i, i + 20).join(""));
            const many = l[i] == "*"; if (many) i++;
            let s = word(), front = "", behind = "";
            if (l[i] == "|") { i++; front = s; s = word(); }
            if (l[i] == "/") { i++; behind = word(); }
            if (!many) out.push([n, front, s, behind]);
            else { const x = [...s]; for (let k = 0; k < x.length; k++) if (x[k] == "-" && k) { for (let c = x[k - 1].codePointAt(0) + 1; c <= x[k + 1].codePointAt(0); c++) out.push([n, "", String.fromCodePoint(c), ""]); k++; } else out.push([n, "", x[k], ""]); }
        }
    }
}

// The rules of a language put into force: {own: text -> elements, befores, settings}. An element that is
// new points into lists of nodes; a node is {level, weight} or, when it is new, {level, tailored: true}.
function tailor(rules) {
    const settings = [], own = new Map(), fronts = new Map(), nodes = new Map(), room = new Map(longest);
    const list = rules => parsed(rules, settings);
    const node = (p) => { if (!nodes.has(p)) nodes.set(p, [{ level: 1, weight: p, p }]); return nodes.get(p); };
    // Where the weight that goes without saying stands: at a stronger node, or behind what is below it.
    const usual = (l, i, level) => {
        if (l[i].level >= level) return i;
        if (!(level == 2 ? l[i].low2 : l[i].low3)) return i;
        do i++; while (l[i].tailored || l[i].level > level || l[i].weight < (level == 2 ? S : COMMON));
        return i;
    };
    const weak = (l, i, weight, level) => {
        const common = level == 2 ? S : COMMON;
        if (weight == common) return usual(l, i, level);
        const low = level == 2 ? "low2" : "low3";
        if (weight > 0 && weight < common && !l[i][low]) {
            l[i][low] = true;
            const middle = { level, weight: common };
            if (level == 2 && l[i].low3) { middle.low3 = true; l[i].low3 = false; }
            l.splice(i + 1, 0, { level, weight }, middle);
            return i + 1;
        }
        for (; i + 1 < l.length; i++) {
            const next = l[i + 1];
            if (next.level < level) break;
            if (next.level == level && !next.tailored) { if (next.weight == weight) return i + 1; if (next.weight > weight) break; }
        }
        l.splice(i + 1, 0, { level, weight });
        return i + 1;
    };
    let es = [];
    // The list and the place in it of the last element that is as strong as asked; what is weaker behind it goes.
    const find = level => {
        for (; ; es.pop()) { if (!es.length) { es = [[0, 0, 0, 0]]; break; } if (strength(es[es.length - 1]) <= level) break; }
        const e = es[es.length - 1];
        if (Array.isArray(e[0])) return [e[0], e[0].indexOf(e[2])];
        if (e[0] >= UNASSIGNED) throw new Error("behind what is not assigned");
        const l = node(e[0]);
        let i = 0;
        if (level >= 2) { i = weak(l, i, e[1], 2); if (level >= 3) i = weak(l, i, e[2], 3); }
        return [l, i];
    };
    const now = text => {
        const x = [...nfd(text)], out = [];
        for (let i = 0; i < x.length;) {
            let n = Math.min(room.get(x[i]) || 1, x.length - i);
            while (n > 1 && !own.has(x.slice(i, i + n).join("")) && !root.has(x.slice(i, i + n).join(""))) n--;
            const key = x.slice(i, i + n).join("");
            out.push(...(i && fronts.get(x[i - 1] + "|" + key) || own.get(key) || base(key)).map(e => e.slice())); i += n;
        }
        return out;
    };
    const special = { "last regular": () => [HAN, S, COMMON, 0], "last primary ignorable": () => [0, 0xFBB6, COMMON, 0], "first primary ignorable": () => [0, 0x8200, COMMON, 0],
        "last tertiary ignorable": () => [0, 0, 0, 0], "first secondary ignorable": () => [0, 0, 0x3D, 2], "last secondary ignorable": () => [0, 0, 0x3D, 2] };
    let behindReset = false;
    for (const rule of list(rules)) {
        if (rule[0] == "&") {
            const [, level, text, place] = rule;
            es = place ? [special[place]()] : now(text);
            if (!level) continue;
            let [l, i] = find(level);
            while (l[i].level > level) i--;
            if (l[i].level == level && l[i].tailored) i--;
            else if (level == 1) { l = node(before(l[0].p)); i = l.length - 1; }
            else {
                i = usual(l, i, 2); if (level >= 3) i = usual(l, i, 3);
                const p = l[0].p, common = level == 2 ? S : COMMON;
                // the weight that comes right before this one
                const known = [...(byPrimary.get(p) || [])], at = l[i].level == level ? l[i].weight : common;
                let above = S; for (let k = i; k >= 0 && l[k].level > 1; k--) if (l[k].level == 2 && !l[k].tailored) { above = l[k].weight; break; }
                const lower = (level == 2 ? known.map(x => x >> 6) : known.filter(x => x >> 6 == above).map(x => x & 63)).filter(x => x < at && x > 0).sort((a, b) => b - a)[0] || (level == 2 ? 0x100 : 1);
                if (l[i].level == level) {
                    let k = i - 1, w;
                    for (; ; k--) { if (l[k].level < level) { w = common; break; } if (l[k].level == level && !l[k].tailored) { w = l[k].weight; break; } }
                    if (w == lower) i--; else { l.splice(i, 0, { level, weight: lower }); }
                } else i = weak(l, i, lower, level);
            }
            es[es.length - 1] = [l, strength(es[es.length - 1]), l[i]];
            continue;
        }
        const [level, front, text, behind] = rule;
        if (level != NONE) {
            let [l, i] = find(level);
            const e = es[es.length - 1];
            if (level >= 2) { i = usual(l, i, 2); if (level >= 3) i = usual(l, i, 3); }
            while (i + 1 < l.length && l[i + 1].level > level) i++;
            const fresh = { level, tailored: true };
            l.splice(i + 1, 0, fresh);
            es[es.length - 1] = [l, Math.min(level, strength(e)), fresh];
        }
        // capital or small: as the letters of the text are
        const strong = es.filter(e => strength(e) == 1).length, sizes = [], key = nfd(text);
        if (strong) {
            let n = 0, last = 0;
            for (const e of base(text)) if (e[0]) { n++; if (n < strong) sizes.push(e[3]); else if (n == strong) last = e[3]; else if (e[3] != last) { last = 1; break; } }
            if (n >= strong) sizes.push(last);
        }
        es = es.map(e => { const s = strength(e), c = s == 1 ? sizes.shift() || 0 : s == 3 ? 2 : 0; return [e[0], e[1], e[2], c]; });
        const all = es.map(e => e.slice()).concat(behind ? now(behind) : []);
        if (front) fronts.set(nfd(front) + "|" + key, all);
        else { own.set(key, all); const c = [...key][0]; room.set(c, Math.max(room.get(c) || 1, [...key].length)); }
    }
    return { own, fronts, settings, nodes };
}

// --- numbers again -----------------------------------------------------------------------------------

// gaps[level]: weight -> how many new ones may follow it
const gaps = [null, new Map(), new Map(), new Map()], made = {};
const wide = (level, weight, n) => gaps[level].set(weight, Math.max(gaps[level].get(weight) || 0, n));
// Gives each new node its weights: [primary, n-th behind it, secondary, n-th, tertiary, n-th].
function weigh(t) {
    for (const l of t.nodes.values()) {
        let [p, pn, s, sn, w, wn] = [l[0].p, 0, S, 0, COMMON, 0];
        for (const x of l) {
            if (x.level == 1) { if (x.tailored) pn++; [s, sn, w, wn] = [S, 0, COMMON, 0]; if (!p && !pn) [s, w] = [0, 0]; }
            else if (x.level == 2) { if (x.tailored) sn++; else [s, sn] = [x.weight, 0]; [w, wn] = [COMMON, 0]; }
            else if (x.level == 3) { if (x.tailored) wn++; else [w, wn] = [x.weight, 0]; }
            x.is = [p, pn, s, sn, w, wn];
            wide(1, p, pn); wide(2, s, sn); wide(3, w, wn);
        }
    }
}
// A script that begins with x: by the names of ISO 15924 that rules have.
const SCRIPTS = { Latn: "LATIN", Grek: "GREEK", Cyrl: "CYRILLIC", Hebr: "HEBREW", Arab: "ARABIC", Ethi: "ETHIOPIC", Deva: "DEVANAGARI", Beng: "BENGALI", Guru: "GURMUKHI", Gujr: "GUJARATI", Orya: "ORIYA",
    Taml: "TAMIL", Telu: "TELUGU", Knda: "KANNADA", Mlym: "MALAYALAM", Sinh: "SINHALA", Thai: "THAI", Hang: "HANGUL", Kana: "HIRAGANA", Bopo: "BOPOMOFO", Hani: "HAN", digit: "DIGIT" };

for (const lang of ["root", ...new Set(LOCALES.flatMap(t => [t.replace("-", "_"), t.split("-")[0]]))]) {
    if (!fs.existsSync(path.join(from, "collation", lang + ".xml"))) continue;
    for (const kind of ["standard", "search", ...Object.keys(KINDS)]) {
        if (KINDS[kind] !== undefined && !(lang == "root" ? KINDS[kind] == "" : KINDS[kind].split(" ").includes(lang.split("_")[0]))) continue;
        const rules = rules_of(lang, kind);
        if (rules === null || !rules.trim()) continue;
        const t = made[lang.replace("_", "-") + "/" + kind] = tailor(rules);
        weigh(t);
    }
}
module.exports = { made, root, base, befores };

const DIGITS_ROOM = 270, numbers = [null, new Map(), new Map(), new Map()];
{
    // numbers as wholes ("9" before "10") get room behind the place that is kept for them
    const numeric = starts.find(s => s[2].includes("numeric"))[0];
    wide(1, numeric, DIGITS_ROOM);
    let n = 1;
    primaries.add(FIRST_HAN);
    for (const p of [...primaries].sort((a, b) => a - b)) {
        numbers[1].set(p, n); n += 1 + (gaps[1].get(p) || 0);
        if (p == FIRST_HAN) n += HAN_ROWS.reduce((a, [x, y]) => a + y - x + 1, 0);
    }
    numbers[1].set(0, 0);
    const all = [...root.values(), ...befores.values()].flat();
    for (const level of [2, 3]) {
        n = 1;
        const used = new Set(all.map(e => e[level - 1]).concat(...gaps[level].keys()));
        used.delete(0); numbers[level].set(0, 0);
        for (const w of [...used].sort((a, b) => a - b)) { numbers[level].set(w, n); n += 1 + (gaps[level].get(w) || 0); }
        if (n > (level == 2 ? 65535 : 255)) throw new Error("too many weights of level " + level + ": " + n);
    }
}
const numbered = e => {
    if (Array.isArray(e[0])) {
        const [p, pn, s, sn, t, tn] = e[2].is, level = e[1];
        // an element is no stronger than it was: behind an ignorable one stands an ignorable one
        return [level > 1 && !p ? 0 : place(p) + pn, numbers[2].get(s) + sn, numbers[3].get(t) + tn, e[3]];
    }
    return [place(e[0]), numbers[2].get(e[1]), numbers[3].get(e[2]), e[3]];
};
const place = p => p >= FIRST_HAN && p < UNASSIGNED ? numbers[1].get(FIRST_HAN) + p - FIRST_HAN : numbers[1].get(p);

// --- writing -----------------------------------------------------------------------------------------

function writer() {
    const out = []; let last = -1, p = 0;
    const n = v => { while (v > 127) { out.push(v & 127 | 128); v = Math.floor(v / 128); } out.push(v); }, signed = v => n(v < 0 ? -2 * v - 1 : 2 * v);
    const element = e => { const [a, s, t, c] = numbered(e); n((t * 4 + c) * 2 + (a ? 1 : 0)); if (a) { signed(a - p); p = a; } n(s); };
    return { out, n, signed, element, character(c) { signed(c - last - 1); last = c; } };
}
// Entries that begin with one character together.
function table(own, fronts, only) {
    const by = new Map(), add = (front, key, e) => { const l = [...key], c = l[0]; if (!by.has(c)) by.set(c, []); by.get(c).push([front, l.slice(1).join(""), e]); };
    for (const [k, e] of own) add("", k, e);
    for (const [k, e] of fronts) { const at = k.indexOf("|"); add(k.slice(0, at), k.slice(at + 1), e); }
    const w = writer();
    for (const c of only(by)) {
        const l = by.get(c);
        w.character(c.codePointAt(0));
        if (l.length == 1 && !l[0][0] && !l[0][1]) { w.n(4 * l[0][2].length); l[0][2].forEach(w.element); continue; }
        w.n(1); w.n(l.length);
        l.sort((a, b) => [...b[0]].length - [...a[0]].length || [...b[1]].length - [...a[1]].length);
        for (const [front, behind, e] of l) { const f = cps(front), b = cps(behind); w.n(f.length); f.forEach(w.n); w.n(b.length); b.forEach(w.n); w.n(e.length); e.forEach(w.element); }
    }
    return Buffer.from(w.out);
}

const texts = {};
// U+FDD0 and U+FDD1 stand for the beginnings of scripts, which only rules ask for
const inner = k => /^[\uFDD0\uFDD1\uFFFE]/.test(k);
const plain = new Map([...root].filter(([k]) => nfd(k) == k && !inner(k)));
// what is put together of others: is it what its parts are?
for (const [k, e] of root) if (nfd(k) != k && JSON.stringify(base(k)) != JSON.stringify(e)) { const l = [...k]; if (l.length == 1) console.error("not as its parts:", k, k.codePointAt(0).toString(16)); }
const byNumber = by => [...by.keys()].sort((a, b) => a.codePointAt(0) - b.codePointAt(0));
const piece = (a, b) => table([...plain].filter(([k]) => k.codePointAt(0) >= a && k.codePointAt(0) < b), [...befores].filter(([k]) => { const c = k.split("|")[1].codePointAt(0); return c >= a && c < b; }), byNumber);
texts["0"] = piece(0, 0x600); texts["1"] = piece(0x600, 0x3000); texts["2"] = piece(0x3000, 0x10000); texts["3"] = piece(0x10000, 0x110000);
const says = {};
for (const name in made) {
    const { own, fronts, settings } = made[name], said = { settings: [] };
    // a character with rules brings along what the order of all has for it
    const suppressed = settings.filter(s => s.startsWith("suppressContractions")).flatMap(s => { const re = new RegExp(s.slice(21).trim(), "u"), out = []; for (const k of root.keys()) if ([...k].length > 1 && re.test([...k][0])) out.push([...k][0]); return out; });
    const all = new Map([...own].filter(([k]) => !inner(k))), front = new Map(fronts), first = new Set([...all.keys(), ...[...fronts.keys()].map(k => k.split("|")[1])].map(k => [...k][0]));
    for (const c of suppressed) if (!first.has(c)) { first.add(c); }
    for (const c of first) {
        if (!all.has(c)) all.set(c, base(c));
        if (longest.get(c) > 1 && !suppressed.includes(c)) for (const [k, e] of plain) if (k != c && k.startsWith(c) && !all.has(k)) all.set(k, e);
        for (const [k, e] of befores) if (k.split("|")[1][0] == c && !front.has(k)) front.set(k, e);
    }
    const last = m => numbered(m)[0];
    texts[name] = table(all, front, by => name.startsWith("zh/") || /^(ja|ko)\//.test(name) ? [...by.keys()].sort((a, b) => key(by, a) - key(by, b) || a.codePointAt(0) - b.codePointAt(0)) : byNumber(by));
    function key(by, c) { const e = numbered(by.get(c)[by.get(c).length - 1][2][0]); return e[0]; }
    for (const s of settings) if (/^(backwards|caseFirst|alternate|reorder)/.test(s)) said.settings.push(s);
    says[name] = said.settings;
}

// Where scripts begin, and in which order a language has them: rows of [end, difference] for its primaries.
const groups = starts.map(([p, , remark]) => [numbers[1].get(p), remark.replace(/^# (.*?) first primary.*$/, "$1").toUpperCase()]).filter(([, n]) => !n.startsWith("#")).sort((a, b) => a[0] - b[0]);
const END = numbers[1].get(0xE4000000);
function moved(said) {
    const list = said.split(" ").slice(1);
    if (list.join() == "others") return [];
    const part = groups.map(([p, name], i) => ({ name, from: p, to: i + 1 < groups.length ? groups[i + 1][0] : END })).filter(g => g.from < END);
    const SPECIAL = ["SPACE", "PUNCTUATION", "SYMBOL", "CURRENCY", "DIGIT"], named = list.map(x => x == "others" ? x : SCRIPTS[x] || x.toUpperCase());
    const mine = name => part.filter(g => g.name == name || name == "HIRAGANA" && /^(KATAKANA|HRKT)/.test(g.name));
    const missing = named.filter(n => n != "others" && !mine(n).length); if (missing.length) throw new Error("no script " + missing + " in " + said);
    const taken = new Set(named.flatMap(mine)), special = part.filter(g => SPECIAL.includes(g.name) && !taken.has(g));
    special.forEach(g => taken.add(g));
    const others = part.filter(g => !taken.has(g)), sorted = [...special, ...named.flatMap(n => n == "others" ? others : mine(n))];
    if (!named.includes("others")) sorted.push(...others);
    let at = part[0].from; const to = new Map();
    for (const g of sorted) { to.set(g, at - g.from); at += g.to - g.from; }
    const rows = [];
    for (const g of part) if (rows.length && rows[rows.length - 1][1] == to.get(g)) rows[rows.length - 1][0] = g.to; else rows.push([g.to, to.get(g)]);
    return rows;
}

const kinds = {};
for (const k in KINDS) kinds[k] = KINDS[k].split(" ");
const P = c => numbered(root.get(c)[0])[0];
const facts = {
    LOCALES, KINDS: Object.keys(KINDS), kinds: Object.fromEntries(Object.entries(KINDS).filter(([k, v]) => v).map(([k, v]) => [k, v.split(" ")])),
    SAYS: Object.fromEntries(Object.entries(says).filter(([, l]) => l.length).map(([k, l]) => {
        const o = {};
        for (const s of l) if (s.startsWith("reorder")) o.moved = moved(s); else if (s == "backwards 2") o.backwards = true; else if (s == "caseFirst upper") o.first = "upper"; else if (s == "caseFirst off") o.first = "false"; else if (s == "alternate shifted") o.skip = true;
        return [k, o];
    }).filter(([, o]) => Object.keys(o).length)),
    FIRST_HAN: numbers[1].get(FIRST_HAN), HAN_ROWS, UNASSIGNED: END, NUMBERS: numbers[1].get(starts.find(s => s[2].includes("numeric"))[0]),
    LAST_VARIABLE: numbers[1].get(starts.find(s => /SYMBOL first/.test(s[2]))[0]) - 1, COMMON: numbers[2].get(S), COMMON_THIRD: numbers[3].get(COMMON),
};
const Q = zlib.constants, names = Object.keys(texts);
const show = v => v === null ? "none" : Array.isArray(v) ? "[" + v.map(show).join(", ") + "]" : typeof v == "object" ? "{" + Object.entries(v).map(([k, x]) => JSON.stringify(k) + ": " + show(x)).join(", ") + "}" : JSON.stringify(v);
const wrap = s => s.replace(/(.{100,150}?, )/g, "$1\n    ").replace(/ +\n/g, "\n");
const out = [`;;;omg

# tools/browser/intl/order_data.omg
#
# In which order languages have their letters, from Unicode's Common Locale Data Repository
# (CLDR) 48.2. The licence is in ../LICENSE-unicode.txt.
#
# Written by tests/browser/mkcollate.js, which says what is in the tables: do not edit, run that
# again. Each table is packed with Brotli, and written as Base64 behind its length.
# "0" to "3" are the order that all languages begin with, for the characters up to U+05FF, U+2FFF, U+FFFF
# and the rest; "sv/standard" is what Swedish has otherwise.
`];
for (const k in facts) if (k != "kinds") out.push(wrap(`alloc ${k} := ${show(facts[k])}`));
out.push(wrap(`alloc KINDS_OF := ${show(facts.kinds)}`), "", "alloc ALL := {");
let sum = 0;
for (const name of names) {
    const b = texts[name], p = zlib.brotliCompressSync(b, { params: { [Q.BROTLI_PARAM_QUALITY]: 11, [Q.BROTLI_PARAM_LGWIN]: 24, [Q.BROTLI_PARAM_SIZE_HINT]: b.length } });
    sum += p.length; if (process.env.SIZES) console.error(name, b.length, p.length);
    out.push(`    ${JSON.stringify(name)}: [${b.length}, ${JSON.stringify(p.toString("base64"))}],`);
}
out.push("}", "", "proc table(name) { return has_key(ALL, name) ? ALL[name] : none }", "");
if (require.main === module) { process.stdout.write(out.join("\n")); console.error(`${names.length} tables, packed ${sum}; ${numbers[1].get(FIRST_HAN)} primaries, secondaries to ${Math.max(...numbers[2].values())}, tertiaries to ${Math.max(...numbers[3].values())}`); }
