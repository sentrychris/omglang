// tests/code/ask/find_cases.mjs: cases for find.js, on stdout.  node find_cases.mjs SEED COUNT
let seed = +process.argv[2];
const count = +process.argv[3];
function rnd(n) { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) % n; }
const pick = (l) => l[rnd(l.length)];
const words = ["foo", "Foo", "FOO", "fooBar", "foo_bar", "foo-bar", "bar", "a", "ab", "é", "😀", "x1", "12", "(", ")", "foo.", "\"bar\"", " ", "  ", "\t", "Bar", "BAR", "ba", "oo"];
const line = () => { let s = ""; for (let i = 0, n = rnd(8); i < n; i++) s += pick(words) + pick(["", " ", " ", "."]); return s; };
function text() { const l = []; for (let i = 0, n = 1 + rnd(9); i < n; i++) l.push(line()); return l; }
const fair = (l, c) => (c > 0 && c < l.length && (l.charCodeAt(c) & 0xfc00) === 0xdc00 ? c - 1 : c);
const place = (l) => { const i = rnd(l.length); return [i, fair(l[i], rnd(l[i].length + 1))]; };
function selections(l) {
    const out = [], n = pick([1, 1, 1, 1, 2, 3]);
    for (let i = 0; i < n; i++) {
        const a = place(l), k = rnd(4);
        if (k < 2) out.push([...a, ...a]); else if (k === 2) { const b = [a[0], fair(l[a[0]], rnd(l[a[0]].length + 1))]; out.push([...a, ...b]); } else out.push([...a, ...place(l)]);
    }
    return out;
}
const looks = ["foo", "bar", "o", "oo", "a", "ba", "foo bar", ".", " ", "FOO", "\t", "é", "😀", "nothing", "r\nf", "\n"];
const rules = ["fo+", "[a-c]", "^", "$", "\\b", "^.", ".$", "(fo)(o)", "\\w+", "(ba)r?", "x*", "\\s", "[^o]", "a|b", "(", "\\n", "o\\n", "^$", "\\d", "f(?=o)", ".*"];
const puts = ["", "x", "$1", "$0$0", "<$&>", "\\n", "\\t", "$2$1", "\\u$1", "\\U$0", "\\l$0", "Abc", "a-b", "$$", "$9", "foo", "é"];
const plain = [["editor.action.nextMatchFindAction"], ["editor.action.nextMatchFindAction"], ["editor.action.previousMatchFindAction"], ["editor.action.nextSelectionMatchFindAction"], ["editor.action.previousSelectionMatchFindAction"],
    ["actions.find"], ["actions.find"], ["editor.action.startFindReplaceAction"], ["actions.findWithSelection"], ["closeFindWidget"], ["toggleFindCaseSensitive"], ["toggleFindWholeWord"], ["toggleFindRegex"], ["toggleFindInSelection"], ["togglePreserveCase"],
    ["editor.action.replaceOne"], ["editor.action.replaceOne"], ["editor.action.replaceAll"], ["editor.action.selectAllMatches"], ["editor.action.addSelectionToNextFindMatch"], ["editor.action.moveSelectionToNextFindMatch"], ["editor.action.selectHighlights"],
    ["cursorRight"], ["cursorDown"], ["cursorEndSelect"], ["type", { text: "f" }], ["type", { text: "\n" }], ["deleteLeft"], ["undo"], ["editor.action.selectAll"], ["editor"]];
function step(l) {
    const k = rnd(12);
    if (k < 3) return ["find text", rnd(3) ? pick(looks) : pick(rules)];
    if (k === 3) return ["replace text", pick(puts)];
    if (k === 4) return ["select", selections(l)];
    if (k === 5 && rnd(2)) {
        const a = {};
        if (rnd(3)) a.searchString = rnd(2) ? pick(looks) : pick(rules);
        if (rnd(2)) a.replaceString = pick(puts);
        for (const [n, p] of [["isRegex", 2], ["matchWholeWord", 4], ["isCaseSensitive", 3], ["preserveCase", 4], ["findInSelection", 4]]) if (rnd(p) === 0) a[n] = rnd(4) > 0;
        return ["editor.actions.findWithArgs", a];
    }
    return pick(plain);
}
const groups = [];
for (let made = 0; made < count;) {
    const options = {};
    if (rnd(4) === 0) options.loop = false;
    if (rnd(5) === 0) options.cursorMoveOnType = false;
    if (rnd(3) === 0) options.seedSearchStringFromSelection = pick(["never", "always", "selection"]);
    if (rnd(4) === 0) options.autoFindInSelection = pick(["always", "multiline"]);
    if (rnd(6) === 0) options.closeOnResult = true;
    const g = { lang: "plaintext", options, cases: [] };
    for (let i = 0; i < 25; i++, made++) {
        const l = text(), steps = [];
        if (rnd(3)) steps.push([pick(["actions.find", "editor.action.startFindReplaceAction"])], ["find text", rnd(3) ? pick(looks) : pick(rules)]);
        if (rnd(3) === 0) steps.push(["toggleFindRegex"]);
        for (let k = 0, n = 1 + rnd(7); k < n; k++) steps.push(step(l));
        g.cases.push([l.join(rnd(8) ? "\n" : "\r\n"), selections(l), steps]);
    }
    groups.push(g);
}
console.log(JSON.stringify(groups));
