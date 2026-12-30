// tests/code/ask/fold_cases.mjs: cases for fold.js, on stdout.  node fold_cases.mjs SEED COUNT
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

let seed = +process.argv[2];
const count = +process.argv[3];
const top = path.join(path.dirname(fileURLToPath(import.meta.url)), "../../..");
function rnd(n) { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) % n; }
const pick = (l) => l[rnd(l.length)];
const real = {
    javascript: "src/runtime/omg_rt.js", c: "src/runtime/raw_rt.h", python: null, markdown: "docs/agents/pitfalls.md", plaintext: "docs/HANDOFF.md", rust: "rust/runtime/src/lib.rs"
};
const marks = {
    javascript: ["//#region one", "// endregion"], c: ["#pragma region x", "#pragma endregion"], python: ["# region a", "# endregion"], markdown: ["<!-- #region a -->", "<!-- #endregion -->"], rust: ["// region", "//#endregion"],
    plaintext: ["// region", "#endregion"], css: ["/* #region a */", "/* #endregion */"]
};
const opens = { javascript: "/* a", c: "/** b", css: "/*", rust: "/* c", python: "'''", markdown: "- a", plaintext: "x" };
const lines = {};
for (const [k, f] of Object.entries(real)) if (f && fs.existsSync(path.join(top, f))) lines[k] = fs.readFileSync(path.join(top, f), "utf8").split("\n").filter(l => l.length < 60);
// random depths, so that blocks lie in blocks, some of them crooked
function text(lang) {
    const out = [], n = 3 + rnd(26);
    if (lines[lang] && rnd(3) === 0) { const at = rnd(lines[lang].length - n); return lines[lang].slice(at, at + n).join("\n"); }
    let depth = 0;
    const unit = pick(["\t", "  ", "    "]);
    for (let i = 0; i < n; i++) {
        depth = Math.max(0, depth + pick([0, 0, 1, 1, -1, -1, -2, 2]));
        const lead = unit.repeat(depth) + (rnd(12) === 0 ? " " : "");
        const k = rnd(14);
        out.push(k < 2 ? (rnd(2) ? "" : lead) : k === 2 ? lead + marks[lang][0] : k === 3 ? lead + marks[lang][1] : k === 4 ? lead + opens[lang] : lead + pick(["a", "b {", "}", "word word", "é😀", "x()"]));
    }
    return out.join(rnd(8) === 0 ? "\r\n" : "\n");
}
const place = (l) => { const i = rnd(l.length); return [i, pick([0, l[i].length, rnd(l[i].length + 1)])]; };
function selections(l) {
    const out = [], n = pick([1, 1, 1, 2, 3]);
    for (let i = 0; i < n; i++) { const a = place(l); out.push(rnd(3) ? [...a, ...a] : [...a, ...place(l)]); }
    return out;
}
const plain = ["editor.fold", "editor.fold", "editor.unfold", "editor.unfold", "editor.toggleFold", "editor.toggleFold", "editor.foldRecursively", "editor.unfoldRecursively", "editor.toggleFoldRecursively", "editor.foldAll", "editor.foldAll",
    "editor.unfoldAll", "editor.foldAllBlockComments", "editor.foldAllMarkerRegions", "editor.unfoldAllMarkerRegions", "editor.foldAllExcept", "editor.unfoldAllExcept", "editor.foldLevel1", "editor.foldLevel2", "editor.foldLevel3",
    "editor.gotoParentFold", "editor.gotoPreviousFold", "editor.gotoNextFold", "editor.createFoldingRangeFromSelection", "editor.createFoldingRangeFromSelection", "editor.removeManualFoldingRanges", "editor.toggleImportFold"];
const edits = [["type", { text: "\n" }], ["type", { text: "x" }], ["deleteLeft"], ["deleteRight"], ["tab"], ["outdent"], ["editor.action.deleteLines"], ["editor.action.copyLinesDownAction"], ["editor.action.insertLineAfter"], ["editor.action.insertLineBefore"], ["undo"],
    ["cursorDown"], ["cursorUp"], ["cursorDownSelect"], ["cursorRight"], ["cursorLeft"], ["editor.action.selectAll"]];
function step(l) {
    const k = rnd(10);
    if (k < 5) return [pick(plain)];
    if (k === 5) {
        const a = {};
        if (rnd(2)) a.levels = 1 + rnd(3);
        if (rnd(2)) a.direction = pick(["up", "down"]);
        if (rnd(3) === 0) a.selectionLines = [rnd(l.length)];
        return [pick(["editor.fold", "editor.unfold"]), a];
    }
    if (k === 6) return ["select", selections(l)];
    return pick(edits);
}
// what a language server might say
function given(l) {
    const out = [];
    for (let i = 0, n = rnd(12); i < n; i++) { const a = rnd(l.length); out.push([a, a + rnd(l.length - a), pick(["", "", "comment", "region", "imports"])]); }
    return out;
}
const groups = [];
let made = 0;
while (made < count) {
    const lang = pick(Object.keys(marks));
    const by = rnd(4) === 0;
    const g = { lang, given: by, options: { foldingMaximumRegions: rnd(4) ? 5000 : pick([10, 10, 11, 13]), foldingImportsByDefault: rnd(4) === 0 }, model: { tabSize: pick([2, 4, 8]), insertSpaces: true }, cases: [] };
    for (let i = 0; i < 20; i++, made++) {
        const t = text(lang), l = t.split(/\r?\n/), steps = [];
        for (let k = 0, n = 1 + rnd(6); k < n; k++) steps.push(step(l));
        g.cases.push([t, selections(l), steps, by ? given(l) : 0]);
    }
    groups.push(g);
}
console.log(JSON.stringify(groups));
