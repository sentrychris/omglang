// What the editor asks the language server, on a small two-file project.

import { after, test } from 'node:test';
import * as assert from 'node:assert/strict';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';

import { FileAnalysis, registerBuiltinNames } from '../server/src/analysis';
import { BUILTINS } from '../server/src/builtins';
import { DEFAULT_DIAGNOSTICS, codeActions, diagnose } from '../server/src/diagnostics';
import { completion, hover, signatureHelp } from '../server/src/features';
import { formatLines } from '../server/src/format';
import { positionAt } from '../server/src/lexer';
import {
    definition, documentLinks, documentSymbols, foldingRanges, highlights, prepareRename,
    references, rename, workspaceSymbols
} from '../server/src/navigation';
import { TOKEN_MODIFIERS, TOKEN_TYPES, semanticTokens } from '../server/src/semantic';
import { Workspace, pathToUri } from '../server/src/workspace';

registerBuiltinNames(BUILTINS.map((b) => b.name));

const SHAPES = `;;;omg
# Small helpers for shapes.

alloc PI := 3.14159

# Area of a circle.
# @param r the radius
# @return the area, as a float
proc circle_area(r) {
    return PI * r * r
}

proc make_point(x, y) {
    return {x: x, y: y, label: "p"}
}
`;

const MAIN = `;;;omg
import "./shapes.omg" as shapes

alloc LIMIT := 10
alloc total := 0   # running total

# Adds up to n.
proc sum_to(n) {
    alloc acc := 0
    alloc i := 0
    loop i < n {
        acc := acc + i
        i := i + 1
    }
    return acc
}

proc make_counter(start) {
    alloc n := start
    proc tick(step) {
        n := n + step
        return n
    }
    return tick
}

alloc pt := shapes.make_point(1, 2)
emit pt.x + shapes.circle_area(2)
emit length("abc") + sum_to(LIMIT)
alloc next := make_counter(5)
emit next(1)
for ch in "hey" {
    emit ascii(ch)
}
try {
    panic("no")
} except err {
    emit err
}
alloc cfg := {name: "omg", size: 3, nested: {deep: true}}
emit cfg.nested.deep
emit 0b1010 + binary(5, 8) + args[0]
`;

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-lsp-features-'));
after(() => fs.rmSync(dir, { recursive: true, force: true }));
fs.writeFileSync(path.join(dir, 'shapes.omg'), SHAPES);
fs.writeFileSync(path.join(dir, 'main.omg'), MAIN);

const ws = new Workspace();
ws.setRoots([dir]);
const mainUri = pathToUri(path.join(dir, 'main.omg'));
const shapesUri = pathToUri(path.join(dir, 'shapes.omg'));
ws.open(mainUri, MAIN);
const main = ws.get(mainUri) as FileAnalysis;

/** The position of the nth occurrence of `needle` in main.omg, `delta` characters in. */
function at(needle: string, delta = 0, nth = 1) {
    let i = -1;
    for (let k = 0; k < nth; k++) i = MAIN.indexOf(needle, i + 1);
    assert.ok(i >= 0, 'no ' + needle);
    return positionAt(main.lex.lineStarts, i + delta);
}

function hoverText(needle: string, delta = 0, nth = 1): string {
    const h = hover(ws, main, at(needle, delta, nth));
    return h ? (h.contents as { value: string }).value : '';
}

/** A scratch file with the cursor at `|`. */
function cursor(text: string): { file: FileAnalysis; pos: { line: number; character: number }; uri: string } {
    const uri = pathToUri(path.join(dir, 'scratch.omg'));
    const i = text.indexOf('|');
    // Without a marker the cursor is not used: the text goes in as it is.
    ws.open(uri, i < 0 ? text : text.slice(0, i) + text.slice(i + 1));
    const file = ws.get(uri) as FileAnalysis;
    return { file, pos: positionAt(file.lex.lineStarts, i), uri };
}

function labels(text: string): string[] {
    const c = cursor(text);
    return completion(ws, c.file, c.pos).map((i) => i.label);
}

test('hover: a builtin shows its signature, parameters, result and a run example', () => {
    const text = hoverText('length');
    assert.match(text, /length\(x\)/);
    assert.match(text, /\*\*Parameters\*\*/);
    assert.match(text, /\*\*Returns\*\* an int/);
    assert.match(text, /# → 5/);
});

test('hover: a proc from another file shows the comment written above it', () => {
    const text = hoverText('circle_area', 2);
    assert.match(text, /proc circle_area\(r\)/);
    assert.match(text, /shapes\.omg/);
    assert.match(text, /Area of a circle\./);
    assert.match(text, /`r`: the radius/);
    assert.match(text, /\*\*Returns\*\* the area, as a float/);
});

test('hover: a comment keeps its angle brackets', () => {
    const c = cursor(';;;omg\n# Runs in <top-level> when `a < b`, not \\<here>.\nproc f|() {\n    return 1\n}\n');
    const text = (hover(ws, c.file, c.pos)?.contents as { value: string }).value;
    assert.match(text, /Runs in &lt;top-level> when `a < b`, not \\&lt;here>\./);
});

test('hover: modules, variables, closures, dict entries, keywords, operators, numbers', () => {
    assert.match(hoverText('shapes', 1, 2), /\*\*Procs\*\* `circle_area\(r\)`, `make_point\(x, y\)`/);
    assert.match(hoverText('"./shapes.omg"', 3), /import ".\/shapes.omg" as shapes/);
    assert.match(hoverText('LIMIT', 1, 2), /alloc LIMIT := 10[\s\S]*global variable · int/);
    assert.match(hoverText('total'), /running total/);
    assert.match(hoverText('next(1)'), /closure `tick\(step\)`/);
    assert.match(hoverText('acc', 0, 2), /local variable of `sum_to`/);
    assert.match(hoverText('pt.x', 3), /dict entry/);
    assert.match(hoverText('cfg.nested.deep', 12), /deep: true[\s\S]*bool/);
    assert.match(hoverText('make_point', 2), /Keys: `x`, `y`, `label`/);
    assert.match(hoverText('err', 1, 2), /caught error/);
    assert.match(hoverText('ch', 0, 2), /loop variable · string/);
    assert.match(hoverText('loop'), /Repeats a block while a condition is truthy/);
    assert.match(hoverText(':='), /Assignment/);
    assert.match(hoverText('0b1010'), /decimal \| `10`/);
    assert.match(hoverText('args'), /The command line/);
    assert.match(hoverText('panic'), /RuntimeError/);
    assert.match(hoverText(';;;omg', 2), /file header/);
    assert.equal(hoverText('running'), '', 'nothing inside a comment');
});

test('completion: members after a dot', () => {
    assert.deepEqual(labels(';;;omg\nimport "./shapes.omg" as shapes\nemit shapes.|\n').sort(), ['PI', 'circle_area', 'make_point']);
    assert.deepEqual(labels(';;;omg\nalloc cfg := {name: "omg", size: 3}\nemit cfg.|\n').sort(), ['name', 'size']);
    assert.deepEqual(
        labels(';;;omg\nimport "./shapes.omg" as shapes\nalloc p := shapes.make_point(1, 2)\nemit p.|\n').sort(),
        ['label', 'x', 'y']
    );
});

test('completion: fits where the cursor is', () => {
    const inProc = labels(';;;omg\nalloc top := 1\nproc f(aa, bb) {\n    alloc local := 1\n    |\n}\n');
    for (const want of ['alloc', 'return', 'aa', 'bb', 'local', 'top', 'f', 'length']) assert.ok(inProc.includes(want), want);
    const expr = labels(';;;omg\nalloc LIMIT := 1\nemit le|\n');
    assert.ok(expr.includes('length') && expr.includes('LIMIT') && expr.includes('true'));
    assert.ok(!expr.includes('alloc'), 'no statement keywords inside an expression');
    assert.deepEqual(labels(';;;omg\nalloc |\n'), [], 'a new name is yours to choose');
    assert.deepEqual(labels(';;;omg\nemit "le|"\n'), [], 'nothing inside a string');
    assert.deepEqual(labels(';;;omg\n# le|\n'), [], 'nothing inside a comment');
    assert.deepEqual(labels(';;;omg\nimport "./shapes.omg" |\n'), ['as']);
    assert.deepEqual(labels(';;;omg\nfor x |\n'), ['in']);
    assert.deepEqual(labels(';;;omg\nimport "./|"\n').sort(), ['main.omg', 'shapes.omg']);
});

test('signature help: builtins with two forms, documented procs, procs of a module', () => {
    let c = cursor(';;;omg\nemit binary(5, |)\n');
    let s = signatureHelp(ws, c.file, c.pos);
    assert.ok(s);
    assert.deepEqual(s.signatures.map((x) => x.label), ['binary(n)', 'binary(n, width)']);
    assert.equal(s.activeSignature, 1);
    assert.equal(s.activeParameter, 1);

    c = cursor(';;;omg\n# Adds.\n# @param a first\n# @param b second\nproc add(a, b) {\n    return a + b\n}\nemit add(1, |\n');
    s = signatureHelp(ws, c.file, c.pos);
    assert.ok(s);
    assert.equal(s.signatures[0].label, 'add(a, b)');
    assert.equal(s.activeParameter, 1);
    assert.deepEqual(s.signatures[0].parameters?.map((p) => (p.documentation as { value: string }).value), ['first', 'second']);

    c = cursor(';;;omg\nimport "./shapes.omg" as shapes\nemit shapes.make_point(1|)\n');
    s = signatureHelp(ws, c.file, c.pos);
    assert.equal(s?.signatures[0].label, 'make_point(x, y)');

    c = cursor(';;;omg\nemit length(hex(|))\n');
    assert.equal(signatureHelp(ws, c.file, c.pos)?.signatures[0].label, 'hex(n)', 'the innermost call');
});

test('go to definition: across files, into dicts, through import paths', () => {
    const d1 = definition(ws, main, at('circle_area', 2));
    assert.equal(d1?.uri, shapesUri);
    assert.equal(d1?.range.start.line, 8);
    const d2 = definition(ws, main, at('sum_to', 1, 2));
    assert.equal(d2?.uri, mainUri);
    assert.equal(d2?.range.start.line, 7);
    assert.equal(definition(ws, main, at('"./shapes.omg"', 3))?.uri, shapesUri);
    const d3 = definition(ws, main, at('pt.x', 3));
    assert.equal(d3?.uri, shapesUri);
    assert.equal(d3?.range.start.line, 13);
    assert.equal(definition(ws, main, at('length')), null, 'builtins have no source');
});

test('references and highlights', () => {
    assert.deepEqual(references(ws, main, at('LIMIT', 1), true).map((r) => r.range.start.line), [3, 28]);
    assert.deepEqual(references(ws, main, at('LIMIT', 1), false).map((r) => r.range.start.line), [28]);
    const across = references(ws, main, at('circle_area', 2), true).map((r) => path.basename(r.uri) + ':' + r.range.start.line);
    assert.deepEqual(across.sort(), ['main.omg:27', 'shapes.omg:8']);
    // `n` of make_counter, as the closure reads and writes it.
    assert.equal(highlights(ws, main, at('alloc n', 6)).length, 4);
});

test('rename: every use, in every file, and no bad names', () => {
    assert.deepEqual(prepareRename(ws, main, at('sum_to', 1))?.placeholder, 'sum_to');
    assert.equal(prepareRename(ws, main, at('length', 1)), null, 'builtins cannot be renamed');
    const edit = rename(ws, main, at('sum_to', 1), 'add_up');
    assert.ok(typeof edit !== 'string');
    assert.deepEqual(edit.changes?.[mainUri].map((e) => e.range.start.line), [7, 28]);
    const across = rename(ws, main, at('circle_area', 2), 'area');
    assert.ok(typeof across !== 'string');
    assert.deepEqual(Object.keys(across.changes ?? {}).map((u) => path.basename(u)).sort(), ['main.omg', 'shapes.omg']);
    assert.match(String(rename(ws, main, at('sum_to', 1), 'loop')), /keyword/);
    assert.equal(typeof rename(ws, main, at('sum_to', 1), '9lives'), 'string');
    assert.match(String(rename(ws, main, at('sum_to', 1), 'total')), /already in use here \(declared on line 5\)/);
    assert.match(String(rename(ws, main, at('sum_to', 1), 'length')), /is a builtin/);
    assert.match(String(rename(ws, main, at('acc', 0, 2), 'LIMIT')), /already in use/, 'a local must not hide a global the proc may read');
});

test('outline, workspace symbols, folding, links', () => {
    const outline = documentSymbols(main).map((s) => s.name + (s.children?.length ? '>' + s.children.map((c) => c.name).join(',') : ''));
    assert.deepEqual(outline, ['shapes', 'LIMIT', 'total', 'sum_to', 'make_counter>tick', 'pt', 'next', 'cfg']);
    assert.deepEqual(workspaceSymbols(ws, 'po').map((s) => s.name), ['make_point']);
    assert.ok(foldingRanges(main).some((r) => r.startLine === 7 && r.endLine === 14));
    assert.equal(documentLinks(ws, main)[0].target, shapesUri);
});

test('semantic tokens say what each name is', () => {
    const data = semanticTokens(main);
    const lines = MAIN.split('\n');
    const seen = new Map<string, string>();
    let line = 0;
    let ch = 0;
    for (let i = 0; i < data.length; i += 5) {
        line += data[i];
        ch = data[i] === 0 ? ch + data[i + 1] : data[i + 1];
        const mods = TOKEN_MODIFIERS.filter((_, b) => data[i + 4] & (1 << b));
        const key = (line + 1) + ':' + lines[line].substr(ch, data[i + 2]);
        seen.set(key, [TOKEN_TYPES[data[i + 3]], ...mods].join(' '));
    }
    assert.equal(seen.get('2:shapes'), 'namespace declaration');
    assert.equal(seen.get('4:LIMIT'), 'variable declaration readonly global');
    assert.equal(seen.get('5:total'), 'variable declaration global');
    assert.equal(seen.get('8:sum_to'), 'function declaration global');
    assert.equal(seen.get('8:n'), 'parameter declaration');
    assert.equal(seen.get('9:acc'), 'variable declaration');
    assert.equal(seen.get('20:tick'), 'function declaration');
    assert.equal(seen.get('27:make_point'), 'method');
    assert.equal(seen.get('28:x'), 'property');
    assert.equal(seen.get('29:length'), 'function defaultLibrary');
    assert.equal(seen.get('31:next'), 'function global', 'a variable holding a closure, where it is called');
    assert.equal(seen.get('42:args'), 'variable defaultLibrary readonly');
    assert.equal(seen.get('40:deep'), 'property declaration');
});

function problems(text: string): string[] {
    const c = cursor(text);
    return diagnose(ws, c.file, DEFAULT_DIAGNOSTICS).map((d) => (d.range.start.line + 1) + ' ' + d.code + ' ' + d.severity);
}

test('diagnostics: the project itself is clean', () => {
    assert.deepEqual(diagnose(ws, main, DEFAULT_DIAGNOSTICS), []);
    assert.deepEqual(diagnose(ws, ws.get(shapesUri) as FileAnalysis, DEFAULT_DIAGNOSTICS), []);
});

test('diagnostics: syntax errors read as the compiler writes them', () => {
    const c = cursor(';;;omg\nemit 1 +\nalloc x := 2\n');
    const ds = diagnose(ws, c.file, DEFAULT_DIAGNOSTICS);
    assert.equal(ds.length, 1);
    assert.equal(ds[0].message.split('\n')[0], "SyntaxError: Unexpected token 'newline'");
    assert.equal(ds[0].range.start.line, 1);
});

test('diagnostics: mistakes the compiler leaves for run time', () => {
    assert.deepEqual(problems(';;;omg\nproc f(a) {\n    return a\n}\nemit f(1, 2)\n'), ['5 arity 1']);
    // The name of a proc that is given another value: nobody knows what a call needs.
    assert.deepEqual(problems(';;;omg\nproc f(a) {\n    return a\n}\nf := proc(a, b) { return a + b }\nemit f(1, 2)\n'), []);
    assert.deepEqual(problems(';;;omg\nalloc x := 1\nalloc x := 2\nemit x\n'), ['3 duplicate-alloc 1']);
    assert.deepEqual(problems(';;;omg\nreturn 1\n'), ['2 return-outside-proc 1']);
    assert.deepEqual(problems(';;;omg\nbreak\n'), ['2 syntax 1']);
    assert.deepEqual(problems(';;;omg\ncount := 1\n'), ['2 undeclared-assignment 2']);
    assert.deepEqual(problems(';;;omg\nalloc total := 1\nemit totl\n'), ['3 undefined-name 2']);
    assert.deepEqual(problems(';;;omg\nemit length(1, 2)\n'), ['2 builtin-arity 2']);
    assert.deepEqual(problems(';;;omg\nimport "./nowhere.omg" as gone\nemit gone.x\n'), ['2 import-not-found 1']);
    assert.deepEqual(problems(';;;omg\nimport "./shapes.omg" as shapes\nemit shapes.circle(1)\n'), ['3 unknown-member 2']);
    assert.deepEqual(problems(';;;omg\nimport "./shapes.omg" as shapes\nshapes.PI := 3\n'), ['3 frozen-write 2']);
    assert.deepEqual(problems(';;;omg\nproc f() {\n    return 1\n    emit 2\n}\nemit f()\n'), ['4 unreachable 4']);
    assert.deepEqual(problems(';;;omg\nproc f(a) {\n    alloc spare := 1\n    return a\n}\nemit f(1)\n'), ['3 unused 4']);
    assert.deepEqual(problems(';;;omg\nproc panic(x) {\n    return 0\n}\n'), ['2 shadows-builtin 2']);
    // A proc of the program goes before the builtin with its name.
    assert.deepEqual(problems(';;;omg\nproc length(a, b) {\n    return a + b\n}\nemit length(1, 2)\n'), []);
    assert.deepEqual(problems(';;;omg\nproc length(a, b) {\n    return a + b\n}\nemit length(1)\n'), ['5 arity 1']);
});

test('default values: counts, names, signatures', () => {
    const top = ';;;omg\nalloc k := 1\nproc f(a, b: Int := k, c := a + b) {\n    alloc k := 5\n    return [a, b, c, k]\n}\n';
    assert.deepEqual(problems(top + 'emit f(1)\nemit f(1, 2)\nemit f(1, 2, 3)\n'), []);
    assert.deepEqual(problems(top + 'emit f()\nemit f(1, 2, 3, 4)\n'), ['7 arity 1', '8 arity 1']);
    let c = cursor(top + 'emit f()\n');
    assert.match(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS)[0].message, /'f' expects 1 to 3 arguments, got 0/);
    assert.deepEqual(problems(';;;omg\nclass Dog {\n    proc init(name, age := 3) {\n        self.name := name + age\n    }\n}\nemit Dog("a").name + Dog("a", 1).name\nemit Dog()\n'), ['8 arity 2']);
    assert.deepEqual(problems(';;;omg\nalloc f := proc(a, b := 2) {\n    return a + b\n}\nemit f(1) + f(1, 2)\nemit f()\n'), ['6 arity 2']);

    // The value sees what is outside of the proc and the parameters before it.
    c = cursor(top.replace(':= k,', ':= |k,'));
    assert.equal(definition(ws, c.file, c.pos)?.range.start.line, 1);
    c = cursor(top.replace(':= a + b', ':= |a + b'));
    assert.equal(definition(ws, c.file, c.pos)?.range.start.line, 2);
    assert.deepEqual(problems(';;;omg\nproc f(a := b, b := 1) {\n    return a + b\n}\nemit f()\n'), ['2 default-value 1']);
    assert.deepEqual(problems(';;;omg\nproc f(a := nope) {\n    return a\n}\nemit f()\n'), ['2 undefined-name 2']);
    c = cursor(';;;omg\nproc f(a := 1, b) {\n    return a + b\n}\n');
    assert.match(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS)[0].message, /^SyntaxError: 'b' needs a default value too, as a parameter before it has one/);

    c = cursor(';;;omg\n# Adds.\n# @param b second\nproc add(a, b := 1 +\n    2) {\n    return a + b\n}\nemit add(1, |\n');
    const s = signatureHelp(ws, c.file, c.pos);
    assert.equal(s?.signatures[0].label, 'add(a, b := 1 + 2)');
    assert.equal((s?.signatures[0].parameters?.[1].documentation as { value: string }).value, 'second');
});

test('diagnostics: settings switch the optional ones off', () => {
    const c = cursor(';;;omg\nproc f(a) {\n    alloc spare := 1\n    return a + nope\n}\nemit f(1)\n');
    const codes = (s: typeof DEFAULT_DIAGNOSTICS): string[] => diagnose(ws, c.file, s).map((d) => String(d.code)).sort();
    assert.deepEqual(codes(DEFAULT_DIAGNOSTICS), ['undefined-name', 'unused']);
    assert.deepEqual(codes({ ...DEFAULT_DIAGNOSTICS, unused: false }), ['undefined-name']);
    assert.deepEqual(codes({ ...DEFAULT_DIAGNOSTICS, undefinedNames: false }), ['unused']);
    assert.deepEqual(codes({ ...DEFAULT_DIAGNOSTICS, enabled: false }), []);
});

function fixed(text: string): string[] {
    const c = cursor(text);
    const src = c.file.text;
    const ds = diagnose(ws, c.file, DEFAULT_DIAGNOSTICS);
    const whole = { start: { line: 0, character: 0 }, end: { line: 999, character: 0 } };
    return codeActions(c.file, c.uri, whole, ds).map((a) => {
        const e = a.edit?.changes?.[c.uri][0];
        assert.ok(e);
        const from = c.file.lex.lineStarts[e.range.start.line] + e.range.start.character;
        const to = c.file.lex.lineStarts[e.range.end.line] + e.range.end.character;
        return a.title + ' => ' + JSON.stringify(src.slice(0, from) + e.newText + src.slice(to));
    });
}

test('quick fixes rewrite the code correctly', () => {
    assert.deepEqual(fixed(';;;omg\ncount := 1\n'), ['Declare with alloc => ";;;omg\\nalloc count := 1\\n"']);
    assert.deepEqual(
        fixed(';;;omg\nalloc x := 1\nalloc x := 2\nemit x\n'),
        ['Assign instead of declaring again => ";;;omg\\nalloc x := 1\\nx := 2\\nemit x\\n"']
    );
    assert.deepEqual(
        fixed(';;;omg\nalloc total := 1\nemit totl\n'),
        ['Change to \'total\' => ";;;omg\\nalloc total := 1\\nemit total\\n"']
    );
    assert.deepEqual(
        fixed(';;;omg\nimport "./shapes.omg" as shapes\nemit 1\n'),
        ['Remove unused import => ";;;omg\\nemit 1\\n"']
    );
});

function formatted(src: string, tabSize = 4, spaces = true): string {
    const uri = pathToUri(path.join(dir, 'fmt.omg'));
    ws.open(uri, src);
    const lines = src.split('\n');
    const edits = formatLines(ws.get(uri) as FileAnalysis, tabSize, spaces);
    // Right to left, so earlier columns stay valid.
    edits.sort((a, b) => b.line - a.line || b.from - a.from);
    for (const e of edits) lines[e.line] = lines[e.line].slice(0, e.from) + e.text + lines[e.line].slice(e.to);
    return lines.join('\n');
}

test('formatting: indentation and trailing spaces, nothing else', () => {
    const messy = ';;;omg\nproc f(a) {\nif a {   \n        emit [\n1,\n2\n]\n} else {\nemit 0\n}\n}\n';
    const tidy = ';;;omg\nproc f(a) {\n    if a {\n        emit [\n            1,\n            2\n        ]\n    } else {\n        emit 0\n    }\n}\n';
    assert.equal(formatted(messy), tidy);
    assert.equal(formatted(tidy), tidy, 'formatting twice changes nothing');
    assert.equal(formatted(messy, 4, false), tidy.replace(/ {4}/g, '\t'));
});

test('formatting: leaves strings, block comments and hand-aligned lines alone', () => {
    const keep = ';;;omg\nalloc s := "two\n   lines  "\n/* a\n      b */\nalloc r := call(1,\n               2)\nalloc d := {a: 1,   # first\n                    # still about a\n            b: 2}\n';
    assert.equal(formatted(keep), keep);
    const carried = ';;;omg\nalloc total := 1 +\n        2 +   # more\n        3\nif total > 1 and\n   total < 9 {\n    emit total\n}\n';
    assert.equal(formatted(carried), carried, 'what carries on behind an operator');
    assert.equal(formatted(';;;omg\nemit "never closed\n  x\n'), ';;;omg\nemit "never closed\n  x\n', 'no guessing in a broken file');
});

test('a format in an f-string', () => {
    const errors = (body: string): string[] =>
        new FileAnalysis('file:///format.omg', ';;;omg\nalloc x := 1\nemit f"' + body + '"\n').syntaxErrors.map((e) => e.message);
    for (const good of ['{x:5}', '{x:*^5}', '{x:日<5}', '{x:+08.3}', '{x:,.2f}', '{x:{x + 1}.{x}}', '{x > 1 ? 2 : 3:02}', '{[x][0:1]}', '{x ?? 2:x}', '{x:>{f"{x:2}" == "" ? 1 : 2}}', '{{x:q}}']) {
        assert.deepEqual(errors(good), [], good);
    }
    for (const bad of ['{x:}', '{x:q}', '{x:.}', '{x:5 }', '{x:{}}', '{x:{x:2}}', '{x:123456}']) assert.deepEqual(errors(bad), ['Unknown format in f-string'], bad);
    for (const bad of ['{x:<05}', '{x:08,}', '{x:.2x}', '{x:,b}']) assert.deepEqual(errors(bad), ['The parts of this format do not go together'], bad);
    // What is in it is a use like any other.
    const src = ';;;omg\nalloc value := 1\nalloc wide := 5\nemit f"{value:{wide}}"\n';
    const uri = pathToUri(path.join(dir, 'format.omg'));
    ws.open(uri, src);
    const f = ws.get(uri) as FileAnalysis;
    assert.deepEqual(f.diagnostics.map((d) => d.message), []);
    assert.ok(f.occurrenceAt(src.lastIndexOf('wide') + 1), 'the width is found');
});

test('an expression over several lines', () => {
    const errors = (src: string): string[] => new FileAnalysis('file:///lines.omg', src).syntaxErrors.map((e) => e.line + ' ' + e.message);
    assert.deepEqual(errors(';;;omg\nalloc a := 1 +\n    2\nalloc b := (a\n    + 2\n    |> hex)\nemit a not in\n    [b]\n'), []);
    assert.equal(errors(';;;omg\nalloc a := 1 +\nemit a\n').length, 1);
    assert.match(errors(';;;omg\nalloc a := (1\n + 2\nemit a\n')[0], /^2 Expected '\)'/, 'a forgotten parenthesis is reported in its line');
});

// ---- Wave 4 syntax & LSP features ------------------------------------------

test('wave 4: none literal, hex/octal/binary & digit separators', () => {
    const src = ';;;omg\nalloc empty := none\nalloc mask := 0xDEAD_BEEF\nalloc perms := 0o7_5_5\nalloc bits := 0b1010_0101\nalloc big := 1_000_000\nalloc flt := 1_000.25_0e+1_0\nemit [empty, mask, perms, bits, big, flt]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    // Hover on `none`, variable holding `none`, and new numeric literals.
    const posOf = (needle: string, delta = 0) => positionAt(c.file.lex.lineStarts, src.indexOf(needle) + delta);
    assert.match((hover(ws, c.file, posOf('none'))?.contents as { value: string }).value, /absence of a value/);
    assert.match((hover(ws, c.file, posOf('empty'))?.contents as { value: string }).value, /global variable · none/);
    assert.match((hover(ws, c.file, posOf('0xDEAD_BEEF'))?.contents as { value: string }).value, /decimal \| `3735928559`/);
    assert.match((hover(ws, c.file, posOf('0o7_5_5'))?.contents as { value: string }).value, /decimal \| `493`/);
    assert.match((hover(ws, c.file, posOf('0b1010_0101'))?.contents as { value: string }).value, /decimal \| `165`/);
    assert.match((hover(ws, c.file, posOf('1_000_000'))?.contents as { value: string }).value, /decimal \| `1000000`/);

    // Completion in expression position includes `none`.
    assert.ok(labels(';;;omg\nalloc x := |\n').includes('none'));

    // Exact compiler error messages for invalid literals.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit 0x\n'), 'Empty hex literal');
    assert.equal(errOf('emit 0x_1\n'), 'Empty hex literal');
    assert.equal(errOf('emit 0x8000000000000000\n'), 'Invalid hex literal');
    assert.equal(errOf('emit 0x7fff_ffff_ffff_ffff\n'), undefined);
    assert.equal(errOf('emit 0o\n'), 'Empty octal literal');
    assert.equal(errOf('emit 0o_7\n'), 'Empty octal literal');
    assert.equal(errOf('emit 0o1000000000000000000000\n'), 'Invalid octal literal');
    assert.equal(errOf('emit 0o777777777777777777777\n'), undefined);
    assert.equal(errOf('emit 0b\n'), 'Empty binary literal');
    assert.equal(errOf('emit 0b_1\n'), 'Empty binary literal');
    assert.equal(errOf('emit 0b' + '1'.repeat(64) + '\n'), 'Invalid binary literal');
    assert.equal(errOf('emit 0b' + '1'.repeat(63) + '\n'), undefined);
});

test('wave 4: compound assignment', () => {
    const src = ';;;omg\nproc calc(n) {\n    alloc x := n\n    x += 1\n    x -= 2\n    x *= 3\n    x /= 2\n    x //= 1\n    x %= 5\n    x &= 7\n    x |= 8\n    x ^= 1\n    x <<= 2\n    x >>= 1\n    alloc d := {v: 1}\n    d.v += 4\n    alloc xs := [10]\n    xs[0] *= 2\n    return d.v + xs[0]\n}\nemit calc(5)\n';
    const uri = pathToUri(path.join(dir, 'compound.omg'));
    ws.open(uri, src);
    const file = ws.get(uri) as FileAnalysis;
    // `x` is read & written by compound assignments (not flagged unused).
    assert.deepEqual(diagnose(ws, file, DEFAULT_DIAGNOSTICS), []);

    // Hover on compound assignment operators (including `|=`).
    const h = hover(ws, file, positionAt(file.lex.lineStarts, src.indexOf('+=')));
    assert.match((h?.contents as { value: string }).value, /Add and assign/);
    const hPipe = hover(ws, file, positionAt(file.lex.lineStarts, src.indexOf('|=')));
    assert.match((hPipe?.contents as { value: string }).value, /Bitwise OR and assign/);

    // Undeclared variable warns without offering broken `alloc x += 1` fix.
    assert.deepEqual(problems(';;;omg\ncount += 1\n'), ['2 undeclared-assignment 2']);
    assert.deepEqual(fixed(';;;omg\ncount += 1\n'), []);

    // Frozen module write via compound assignment is still caught.
    assert.deepEqual(problems(';;;omg\nimport "./shapes.omg" as shapes\nshapes.PI += 1\n'), ['3 frozen-write 2']);
});

test('wave 4: omitted slice start, trailing commas, else if and newlines before else/elif/except', () => {
    const src = ';;;omg\nproc add(\n    a,\n    b,\n) {\n    return a + b\n}\nalloc xs := [1, 2, 3, 4]\nemit xs[:2]\nemit xs[:]\nemit add(\n    1,\n    2,\n)\nif xs[0] == 0 {\n    emit "a"\n}\nelse if xs[0] == 1 {\n    emit "b"\n}\nelif xs[0] == 2 {\n    emit "c"\n}\nelse {\n    emit "d"\n}\ntry {\n    emit xs[0]\n}\nexcept err {\n    emit err\n}\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    // Completion on line after `}` offers `else`, `elif`, `except`.
    const afterBrace = labels(';;;omg\nif true {\n    emit 1\n}\n|\n');
    for (const kw of ['else', 'elif', 'except']) assert.ok(afterBrace.includes(kw), kw);
});

test('wave 4: string escapes \\xNN, \\uNNNN, \\u{H...}', () => {
    const a = new FileAnalysis('file:///esc.omg', ';;;omg\nalloc s := "\\x41\\u00e9\\u{1F600}"\nemit s\n');
    assert.deepEqual(a.syntaxErrors, []);
    const strTok = a.lex.tokens.find((t) => t.kind === 'STR');
    assert.equal(strTok?.value, 'Aé😀');

    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit "\\x4"\n'), 'Invalid \\x escape sequence');
    assert.equal(errOf('emit "\\xGG"\n'), 'Invalid \\x escape sequence');
    assert.equal(errOf('emit "\\u123"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\uD800"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\uDFFF"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\u{}"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\u{110000}"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\u{D800}"\n'), 'Invalid \\u escape sequence');
    assert.equal(errOf('emit "\\u{1234567}"\n'), 'Invalid \\u escape sequence');
});

test('wave 4: f-strings parsing, navigation, hover, completion, rename and errors', () => {
    const src = ';;;omg\nalloc who := "Ada"\nalloc cfg := {port: 8080}\nalloc msg := f"hi {who}, port={cfg.port}, hex={0xff}, braces={{ok}}, nested={f"inner {who}"}"\nemit msg\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx);
    };

    // Inferred string type on `msg`.
    assert.match((hover(ws, c.file, posOf('msg'))?.contents as { value: string }).value, /global variable · string/);
    // Nothing on hover inside literal text of f-string.
    assert.equal(hover(ws, c.file, posOf('port', 2)), null);
    // Hover on variable, dict field, and hex literal inside f-string.
    assert.match((hover(ws, c.file, posOf('who', 2))?.contents as { value: string }).value, /alloc who := "Ada"/);
    assert.match((hover(ws, c.file, posOf('port', 3))?.contents as { value: string }).value, /port: 8080/);
    assert.match((hover(ws, c.file, posOf('0xff'))?.contents as { value: string }).value, /decimal \| `255`/);
    // Go-to-definition from inside f-string (including nested f-string).
    assert.equal(definition(ws, c.file, posOf('who', 2))?.range.start.line, 1);
    assert.equal(definition(ws, c.file, posOf('who', 3))?.range.start.line, 1);
    // Rename updates declaration and both f-string references.
    const ren = rename(ws, c.file, posOf('who', 2), 'person');
    assert.ok(typeof ren !== 'string');
    assert.equal(ren.changes?.[c.uri].length, 3);
    // Semantic tokens include occurrences inside f-string expressions.
    assert.ok(semanticTokens(c.file).length >= 5 * 8);

    // Completion inside `{...}` vs literal part of f-string (including empty `{|}` and unclosed `{cfg.|`).
    assert.deepEqual(labels(';;;omg\nalloc cfg := {port: 8080}\nemit f"hi | {cfg.port}"\n'), []);
    assert.deepEqual(labels(';;;omg\nalloc cfg := {port: 8080}\nemit f"port={cfg.|}"\n'), ['port']);
    assert.deepEqual(labels(';;;omg\nalloc cfg := {port: 8080}\nemit f"port={cfg.|\n'), ['port']);
    assert.ok(labels(';;;omg\nalloc who := "Ada"\nemit f"hi {|}"\n').includes('who'));

    // Undefined name inside f-string is reported at exact offset.
    assert.deepEqual(problems(';;;omg\nemit f"hi {missing}"\n'), ['2 undefined-name 2']);

    // Exact f-string syntax errors.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0];
    assert.equal(errOf('emit f"bad }"\n')?.message, "Single '}' in f-string");
    assert.equal(errOf('emit f"empty {}"\n')?.message, 'Empty expression in f-string');
    assert.equal(errOf('emit f"empty {   }"\n')?.message, 'Empty expression in f-string');
    assert.equal(errOf('emit f"{ /* comment */ }"\n')?.message, 'Empty expression in f-string');
    assert.equal(errOf('emit f"{ # hi\n }"\n')?.message, 'Empty expression in f-string');
    assert.equal(errOf('emit f"{\u00a0}"\n')?.message, "Unexpected character '\u00a0'");
    assert.equal(errOf('emit f"unclosed {x"\n')?.message, 'Unterminated expression in f-string');
    assert.equal(errOf('emit f"{(1}}"\n')?.message, 'Unterminated expression in f-string');
    assert.equal(errOf('emit f"{ {a: 1) }"\n')?.message, 'Unterminated expression in f-string');
    assert.equal(errOf('emit f"{if"{"}"\n')?.message, "Unexpected token 'if'");
    assert.equal(errOf('emit f"unclosed\n')?.message, 'Unterminated string starting');
    assert.equal(errOf('emit f"{1 2}"\n')?.message, "Unexpected token 'number'");
    assert.equal(errOf('emit f"\n{@}"\n')?.line, 2);
    // Invalid `\u{}` inside f-string reports only the escape error, not a spurious empty-expr error.
    const uEmpty = new FileAnalysis('file:///t.omg', 'emit f"\\u{}"\n');
    assert.deepEqual(uEmpty.syntaxErrors.map((e) => e.message), ['Invalid \\u escape sequence']);
});

test('wave 4: for over dicts and 2-variable for loops', () => {
    const src = ';;;omg\nalloc d := {a: 1, b: 2}\nfor k in d {\n    emit k\n}\nfor key, val in d {\n    emit f"{key}={val}"\n}\nfor idx, ch in "hi" {\n    emit f"{idx}:{ch}"\n}\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx);
    };
    assert.match((hover(ws, c.file, posOf('k', 2))?.contents as { value: string }).value, /loop variable · string/);
    assert.match((hover(ws, c.file, posOf('key', 2))?.contents as { value: string }).value, /loop variable · string/);
    assert.match((hover(ws, c.file, posOf('idx', 2))?.contents as { value: string }).value, /loop variable · int/);
    assert.match((hover(ws, c.file, posOf('ch', 2))?.contents as { value: string }).value, /loop variable · string/);

    // Completion after `for a, |` and `for a, b |`.
    assert.deepEqual(labels(';;;omg\nfor k, |\n'), []);
    assert.deepEqual(labels(';;;omg\nfor k, v |\n'), ['in']);

    // Missing second identifier after comma.
    assert.equal(new FileAnalysis('file:///t.omg', 'for k, in d {}\n').syntaxErrors[0]?.message, "Expected identifier after ','");
});

test('wave 4: anonymous proc expressions', () => {
    const src = ';;;omg\nproc make_adder(base) {\n    alloc offset := base\n    return proc(x, y,) {\n        alloc sum := offset + x + y\n        return sum\n    }\n}\nalloc add5 := make_adder(5)\nemit add5(1, 2)\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx);
    };
    // Hover on closure variable, param, and local of anonymous proc.
    assert.match((hover(ws, c.file, posOf('add5'))?.contents as { value: string }).value, /closure `proc\(x, y\)`/);
    assert.match((hover(ws, c.file, posOf('x', 2))?.contents as { value: string }).value, /parameter of `proc\(x, y\)`/);
    assert.match((hover(ws, c.file, posOf('sum', 2))?.contents as { value: string }).value, /local variable of `proc\(x, y\)`/);

    // Signature help on variable holding anonymous proc.
    const sig = cursor(';;;omg\nalloc f := proc(a, b) {\n    return a + b\n}\nemit f(1, |)\n');
    const sh = signatureHelp(ws, sig.file, sig.pos);
    assert.equal(sh?.signatures[0].label, 'f(a, b)');
    assert.equal(sh?.activeParameter, 1);

    // Arity check on variable holding anonymous proc.
    assert.deepEqual(problems(';;;omg\nalloc f := proc(a, b) {\n    return a + b\n}\nemit f(1)\n'), ['5 arity 2']);

    // Forward-reference capture check inside anonymous proc.
    assert.deepEqual(
        problems(';;;omg\nproc outer() {\n    alloc f := proc() {\n        return later\n    }\n    alloc later := 1\n    return f\n}\nemit outer()\n'),
        ['4 captured-before-declared 1']
    );

    // `break` inside anonymous proc does not see outer loop.
    assert.deepEqual(
        problems(';;;omg\nloop true {\n    alloc f := proc() {\n        break\n    }\n    emit f\n}\n'),
        ['4 syntax 1']
    );

    // Completion inside anonymous proc sees params and outer locals, not inside param list.
    assert.deepEqual(labels(';;;omg\nalloc f := proc(a, |)\n'), []);
    const bodyComp = labels(';;;omg\nproc outer(p) {\n    alloc f := proc(q) {\n        return |\n    }\n    return f\n}\n');
    assert.ok(bodyComp.includes('p') && bodyComp.includes('q') && bodyComp.includes('none'));

    // Rename param inside anonymous proc.
    const ren = rename(ws, c.file, posOf('x', 2), 'dx');
    assert.ok(typeof ren !== 'string');
    assert.equal(ren.changes?.[c.uri].length, 2);
});

// ---- Wave 5 syntax, std/ imports & OS builtins ------------------------------

test('wave 5: ranges (.., ..=) and membership (in, not in)', () => {
    const src = ';;;omg\nalloc r1 := 0..5\nalloc r2 := 1..=5\nalloc flt := 1.5\nalloc ok := 3 in 0..5\nalloc miss := "z" not in {a: 1}\nfor i in 0..5 {\n    emit i\n}\nfor idx, v in 10..=12 {\n    emit idx + v\n}\nemit [r1, r2, flt, ok, miss, not 9 in [1, 2]]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    // Tokenizing 1..5, 1..=5 vs 1.5.
    const toks = (code: string) => new FileAnalysis('file:///t.omg', code).lex.tokens.filter((t) => t.kind !== 'NL' && t.kind !== 'EOF').map((t) => t.kind);
    assert.deepEqual(toks('1..5\n'), ['NUM', 'DOTDOT', 'NUM']);
    assert.deepEqual(toks('1..=5\n'), ['NUM', 'DOTDOTEQ', 'NUM']);
    assert.deepEqual(toks('1.5\n'), ['FNUM']);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx + delta);
    };
    assert.match((hover(ws, c.file, posOf('r1'))?.contents as { value: string }).value, /global variable · list/);
    assert.match((hover(ws, c.file, posOf('r2'))?.contents as { value: string }).value, /global variable · list/);
    assert.match((hover(ws, c.file, posOf('ok'))?.contents as { value: string }).value, /global variable · bool/);
    assert.match((hover(ws, c.file, posOf('miss'))?.contents as { value: string }).value, /global variable · bool/);
    assert.match((hover(ws, c.file, posOf('emit i', 5))?.contents as { value: string }).value, /loop variable · int/);
    assert.match((hover(ws, c.file, posOf('idx + v'))?.contents as { value: string }).value, /loop variable · int/);
    assert.match((hover(ws, c.file, posOf('idx + v', 6))?.contents as { value: string }).value, /loop variable · int/);
    assert.match((hover(ws, c.file, posOf('..'))?.contents as { value: string }).value, /Exclusive range/);
    assert.match((hover(ws, c.file, posOf('..='))?.contents as { value: string }).value, /Inclusive range/);
    assert.match((hover(ws, c.file, posOf('in 0..5'))?.contents as { value: string }).value, /Tests membership/);

    // Expression completion includes `in`.
    assert.ok(labels(';;;omg\nemit x |\n').includes('in'));

    // Exact compiler error messages.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit 1..2..3\n'), 'Range expressions cannot be chained');
    assert.equal(errOf('emit 1..=2..=3\n'), 'Range expressions cannot be chained');
    assert.equal(errOf('emit 1..\n'), "Unexpected token 'newline'");
    assert.equal(errOf('emit 1 not in\n'), "Unexpected token 'newline'");
});

test('wave 5: ternary conditional expression (?:)', () => {
    const src = ';;;omg\nalloc flag := true\nalloc label := flag ? "yes" : "no"\nalloc chain := false ? 1 : false ? 2 : 3\nalloc nested := true ? false ? 10 : 20 : 30\nalloc mixed := flag ? 1 : "two"\nalloc multi := flag ?\n    [1, 2, 3][flag ? 0 : 1 : 3]\n    : []\nemit [label, chain, nested, mixed, multi]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string) => positionAt(c.file.lex.lineStarts, src.indexOf(needle));
    assert.match((hover(ws, c.file, posOf('label'))?.contents as { value: string }).value, /global variable · string/);
    assert.match((hover(ws, c.file, posOf('chain'))?.contents as { value: string }).value, /global variable · int/);
    assert.doesNotMatch((hover(ws, c.file, posOf('mixed'))?.contents as { value: string }).value, /· int|· string/);
    assert.match((hover(ws, c.file, posOf('?'))?.contents as { value: string }).value, /Ternary conditional/);

    // All 3 branches are walked for diagnostics.
    assert.deepEqual(problems(';;;omg\nemit missing_c ? missing_t : missing_e\n'), ['2 undefined-name 2', '2 undefined-name 2', '2 undefined-name 2']);

    // Exact compiler error messages.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit true ? 1\n'), "Expected ':' but got '<eof>'");
    assert.equal(errOf('emit true ? 1 :\n'), "Unexpected token '<eof>'");
});

test('wave 5: list comprehensions and isolated scope', () => {
    const src = ';;;omg\nalloc x := 99\nalloc xs := [1, 2, 3]\nalloc squares := [x * x for x in 0..5 if x > 0]\nalloc doubled := [xs * 2 for xs in xs]\nalloc pairs := [f"{k}={v}" for k, v in {a: 1, b: 2} if v > 0]\nalloc matrix := [[i * 10 + j for j in 0..i] for i in 1..=2]\nalloc called := [f(10) for f in [proc(n) { return n + 1 }]]\nalloc clos := [proc() { return item } for item in 0..3]\nemit [x, xs, squares, doubled, pairs, matrix, called, clos]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx + delta);
    };

    // Inferred types & hover on comprehension variables.
    assert.match((hover(ws, c.file, posOf('squares'))?.contents as { value: string }).value, /global variable · list/);
    assert.match((hover(ws, c.file, posOf('[x * x', 1))?.contents as { value: string }).value, /comprehension variable · int[\s\S]*does not leak/);
    assert.match((hover(ws, c.file, posOf('{k}', 1))?.contents as { value: string }).value, /comprehension variable · string/);

    // Go-to-def: `x` inside `elem`/`cond` points to `for x` (line 3), while `iter` `xs` points to outer `alloc xs` (line 2).
    assert.equal(definition(ws, c.file, posOf('[x * x', 1))?.range.start.line, 3);
    assert.equal(definition(ws, c.file, posOf('if x > 0', 3))?.range.start.line, 3);
    assert.equal(definition(ws, c.file, posOf('in xs]', 3))?.range.start.line, 2);
    assert.equal(definition(ws, c.file, posOf('xs * 2'))?.range.start.line, 4);

    // Rename comprehension var `x` only touches comprehension occurrences, never outer `alloc x := 99`.
    const renComp = rename(ws, c.file, posOf('[x * x', 1), 'num');
    assert.ok(typeof renComp !== 'string');
    assert.deepEqual(renComp.changes?.[c.uri].map((e) => e.range.start.line), [3, 3, 3, 3]);

    // Rename outer `x` only touches outer `alloc x` and `emit [x, ...]`, never comprehension `x`.
    const renOuter = rename(ws, c.file, posOf('alloc x', 6), 'outer_x');
    assert.ok(typeof renOuter !== 'string');
    assert.deepEqual(renOuter.changes?.[c.uri].map((e) => e.range.start.line), [1, 9]);

    // Comprehension variable must NOT leak into outer scope.
    assert.deepEqual(problems(';;;omg\nalloc ys := [item * 2 for item in 0..3]\nemit item\n'), ['3 undefined-name 2']);

    // Completion inside comprehension sees loop var in elem/cond, NOT in iter.
    assert.ok(labels(';;;omg\nalloc ys := [| for item in 0..3]\n').includes('item'));
    assert.ok(labels(';;;omg\nalloc ys := [item for item in 0..3 if |]\n').includes('item'));
    assert.ok(!labels(';;;omg\nalloc ys := [item for item in |]\n').includes('item'));
    assert.deepEqual(labels(';;;omg\nalloc ys := [item for item |]\n'), ['in']);

    // Exact compiler error messages.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit [x for x [1, 2]]\n'), "Expected 'in' but got '['");
    assert.equal(errOf('emit [x for 1 in [1]]\n'), "Expected identifier after 'for'");
    assert.equal(errOf('emit [x for a, 1 in [1]]\n'), "Expected identifier after ','");
});

test('wave 5: destructuring declarations, assignments, nested patterns and _ wildcard', () => {
    const src = ';;;omg\nproc pair() {\n    return [1, 2]\n}\nalloc [a, b] := [10, "hi"]\nalloc [n1, [n2, n3]] := [1, [2, 3]]\nalloc [first, _, last] := [7, 8, 9]\nalloc [_, _] := [111, 222]\nalloc [p1, p2,] := pair()\nalloc [] := []\n[a, b] := [b, a]\n[n1, [n2, _]] := [100, [200, 999]]\nproc local_destr() {\n    alloc [u, v] := [1, 2]\n    alloc [u, v] := [v + 1, u + 2]\n    return u + v\n}\nemit [a, b, n1, n2, n3, first, last, p1, p2, local_destr()]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx + delta);
    };

    // Hover & type inference on destructured bindings (literal elements and non-literal init).
    assert.match((hover(ws, c.file, posOf('alloc [a, b]', 7))?.contents as { value: string }).value, /alloc a := 10/);
    assert.match((hover(ws, c.file, posOf('n3'))?.contents as { value: string }).value, /global variable · int/);
    assert.match((hover(ws, c.file, posOf('n2'))?.contents as { value: string }).value, /alloc n2 := 2/);
    assert.match((hover(ws, c.file, posOf('p1'))?.contents as { value: string }).value, /alloc \[p1, p2,\] := pair\(\)/);

    // Go-to-definition from destructuring assignment and uses.
    assert.equal(definition(ws, c.file, posOf('[a, b] := [b, a]', 1))?.range.start.line, 4);
    assert.equal(definition(ws, c.file, posOf('first, last'))?.range.start.line, 6);

    // Rename updates alloc pattern, reassignment pattern, and reads.
    const ren = rename(ws, c.file, posOf('alloc [a, b]', 7), 'alpha');
    assert.ok(typeof ren !== 'string');
    assert.deepEqual(ren.changes?.[c.uri].map((e) => e.range.start.line), [4, 10, 10, 17]);

    // Document outline includes destructured globals and skips `_`.
    const names = documentSymbols(c.file).map((s) => s.name);
    for (const want of ['a', 'b', 'n1', 'n2', 'n3', 'first', 'last', 'p1', 'p2']) assert.ok(names.includes(want), want);
    assert.ok(!names.includes('_'));

    // Duplicate top-level alloc (across statements and within same pattern).
    assert.deepEqual(problems(';;;omg\nalloc a := 1\nalloc [a, b] := [2, 3]\nemit a + b\n'), ['3 duplicate-alloc 1']);
    assert.deepEqual(problems(';;;omg\nalloc [a, a] := [1, 2]\nemit a\n'), ['2 duplicate-alloc 1']);

    // Undeclared destructuring assignment warns without offering a broken `alloc` quick fix.
    assert.deepEqual(problems(';;;omg\n[x, y] := [1, 2]\n'), ['2 undeclared-assignment 2', '2 undeclared-assignment 2']);
    assert.deepEqual(fixed(';;;omg\n[x, y] := [1, 2]\n'), []);

    // Unused local destructured variable warns, while `_` wildcard does not.
    assert.deepEqual(problems(';;;omg\nproc f() {\n    alloc [used, unused_v, _] := [1, 2, 3]\n    return used\n}\nemit f()\n'), ['3 unused 4']);

    // Completion inside `alloc [a, |]` is silent (new names).
    assert.deepEqual(labels(';;;omg\nalloc [a, |]\n'), []);

    // Exact compiler error messages.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('alloc [1, 2] := [1, 2]\n'), "Expected identifier or '[' in destructuring pattern");
    assert.equal(errOf('[1, 2] := [1, 2]\n'), "Expected identifier or '[' in destructuring pattern");
});

test('wave 5: bare return and match/case statements', () => {
    const src = ';;;omg\nproc early(x) {\n    if x < 0 {\n        return\n    }\n    if x == 0 { return }\n    return\n}\nproc describe(v) {\n    match v {\n        case 0 {\n            return "zero"\n        }\n        case 1, 2, 3, {\n            return "small"\n        }\n        else {\n            return "other"\n        }\n    }\n}\nfor i in 0..5 {\n    match i {\n        case 1 {\n            continue\n        }\n        case 4 {\n            break\n        }\n    }\n}\nmatch 1 {\n}\nemit [early(1), describe(2)]\n';
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string) => positionAt(c.file.lex.lineStarts, src.indexOf(needle));
    // Return-type inference across bare return and match arms.
    assert.match((hover(ws, c.file, posOf('early'))?.contents as { value: string }).value, /\*\*Returns\*\* none/);
    assert.match((hover(ws, c.file, posOf('describe'))?.contents as { value: string }).value, /\*\*Returns\*\* string/);
    // Keyword hover for `match` and `case`.
    assert.match((hover(ws, c.file, posOf('match v'))?.contents as { value: string }).value, /Compares a value against `case` arms/);
    assert.match((hover(ws, c.file, posOf('case 0'))?.contents as { value: string }).value, /An arm inside a `match` statement/);

    // Folding includes `match` block and case arms.
    const folds = foldingRanges(c.file);
    assert.ok(folds.some((r) => r.startLine === 9 && r.endLine === 18));

    // Completion: `match` at statement start; `case`/`else` directly inside `match { ... }`; normal stmts inside `case`.
    assert.ok(labels(';;;omg\n|\n').includes('match'));
    assert.deepEqual(labels(';;;omg\nmatch x {\n    |\n}\n'), ['case', 'else']);
    assert.deepEqual(labels(';;;omg\nmatch x {\n    case 1 {\n        emit 1\n    }\n    |\n}\n'), ['case', 'else']);
    assert.ok(labels(';;;omg\nmatch x {\n    case 1 {\n        |\n    }\n}\n').includes('emit'));

    // Diagnostics: bare return outside proc, unreachable after bare return, undefined names inside match.
    assert.deepEqual(problems(';;;omg\nreturn\n'), ['2 return-outside-proc 1']);
    assert.deepEqual(problems(';;;omg\nproc f() {\n    return\n    emit 1\n}\nemit f()\n'), ['4 unreachable 4']);
    assert.deepEqual(problems(';;;omg\nmatch nope_s {\n    case nope_p {\n        emit nope_b\n    }\n}\n'), ['2 undefined-name 2', '3 undefined-name 2', '4 undefined-name 2']);

    // Exact compiler error messages.
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('match 1 case 1 {}\n'), "Expected '{' but got 'case'");
    assert.equal(errOf('match 1 { emit 1 }\n'), "Expected 'case', 'else', or '}' in match statement");
    assert.equal(errOf('match 1 { else {} case 1 {} }\n'), "Expected '}' but got 'case'");
    assert.equal(errOf('match 1 { else {} else {} }\n'), "Expected '}' but got 'else'");
});

test('wave 5: std/ import resolution and new OS builtins (env_get, file_remove, file_rename)', () => {
    const stdRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-lsp-std-'));
    try {
        fs.mkdirSync(path.join(stdRoot, 'std'), { recursive: true });
        fs.mkdirSync(path.join(stdRoot, 'bin', 'std'), { recursive: true });
        fs.mkdirSync(path.join(stdRoot, 'app', 'sub'), { recursive: true });
        const jsonPath = path.join(stdRoot, 'std', 'json.omg');
        const binModPath = path.join(stdRoot, 'bin', 'std', 'extra.omg');
        fs.writeFileSync(jsonPath, ';;;omg\n# Parse JSON text.\nproc parse(text) {\n    return text\n}\nalloc VERSION := 1\n');
        fs.writeFileSync(binModPath, ';;;omg\nproc ping() {\n    return "pong"\n}\n');

        const stdWs = new Workspace();
        stdWs.setRoots([stdRoot]);
        const appPath = path.join(stdRoot, 'app', 'sub', 'main.omg');
        const appUri = pathToUri(appPath);
        const appSrc = ';;;omg\nimport "std/json" as json\nimport "std/extra" as extra\nemit json.parse("{}")\nemit json.VERSION\nemit extra.ping()\nalloc v := env_get("HOME")\nfile_rename("a", "b")\nfile_remove("b")\nemit v\n';
        stdWs.open(appUri, appSrc);
        const app = stdWs.get(appUri) as FileAnalysis;
        assert.deepEqual(diagnose(stdWs, app, DEFAULT_DIAGNOSTICS), []);

        const posOf = (needle: string, delta = 0) => positionAt(app.lex.lineStarts, appSrc.indexOf(needle) + delta);
        // Hover on std/ module, member, and 3 new OS builtins.
        assert.match((hover(stdWs, app, posOf('json.parse'))?.contents as { value: string }).value, /module · json\.omg/);
        assert.match((hover(stdWs, app, posOf('json.parse', 5))?.contents as { value: string }).value, /Parse JSON text\./);
        assert.match((hover(stdWs, app, posOf('env_get'))?.contents as { value: string }).value, /env_get\(name\)/);
        assert.match((hover(stdWs, app, posOf('file_rename'))?.contents as { value: string }).value, /file_rename\(old_path, new_path\)/);
        assert.match((hover(stdWs, app, posOf('file_remove'))?.contents as { value: string }).value, /file_remove\(path\)/);

        // Go-to-definition and document links resolve into std/ and bin/std/.
        assert.equal(definition(stdWs, app, posOf('"std/json"', 2))?.uri, pathToUri(jsonPath));
        assert.equal(definition(stdWs, app, posOf('json.parse', 5))?.uri, pathToUri(jsonPath));
        assert.equal(definition(stdWs, app, posOf('extra.ping', 6))?.uri, pathToUri(binModPath));
        assert.deepEqual(documentLinks(stdWs, app).map((l) => l.target), [pathToUri(jsonPath), pathToUri(binModPath)]);

        // Completion for std/ module members and std/ import paths.
        const compUri = pathToUri(path.join(stdRoot, 'app', 'sub', 'comp.omg'));
        const compLabels = (text: string) => {
            const idx = text.indexOf('|');
            stdWs.open(compUri, text.slice(0, idx) + text.slice(idx + 1));
            const f = stdWs.get(compUri) as FileAnalysis;
            return completion(stdWs, f, positionAt(f.lex.lineStarts, idx)).map((i) => i.label);
        };
        assert.deepEqual(compLabels(';;;omg\nimport "std/json" as json\nemit json.|\n').sort(), ['VERSION', 'parse']);
        assert.deepEqual(compLabels(';;;omg\nimport "std/|"\n').sort(), ['extra', 'json']);

        // Missing std/ module and wrong arity on new builtins produce diagnostics.
        const badUri = pathToUri(path.join(stdRoot, 'app', 'sub', 'bad.omg'));
        stdWs.open(badUri, ';;;omg\nimport "std/nonexistent" as nope\nemit nope.x\nemit env_get()\nfile_remove("a", "b")\nfile_rename("a")\n');
        const badCodes = diagnose(stdWs, stdWs.get(badUri) as FileAnalysis, DEFAULT_DIAGNOSTICS).map((d) => (d.range.start.line + 1) + ' ' + d.code).sort();
        assert.deepEqual(badCodes, ['2 import-not-found', '4 builtin-arity', '5 builtin-arity', '6 builtin-arity']);
    } finally {
        fs.rmSync(stdRoot, { recursive: true, force: true });
    }
});

// ---- Wave 6 syntax & LSP features ------------------------------------------

test('wave 6: nullish coalescing (??), pipe (|>), and exponentiation (**)', () => {
    const src = `;;;omg
proc dbl(x) {
    return x * 2
}
proc add_two(a, b) {
    return a + b
}
proc with_default(opt) {
    alloc v := opt ?? "fallback"
    return v
}
alloc n_qq := none ?? 42
alloc z_qq := 0 ?? "ignored"
alloc p_int := 2 ** 10
alloc p_neg := 2 ** -1
alloc p_flt := 9.0 ** 0.5
alloc p_prec := -2 ** 2 + 2 ** 3 ** 2
alloc piped1 := 5 |> dbl |> add_two(10)
alloc piped2 := "hello" |> length
alloc p_log := []
proc p_push(v, dst) {
    append(dst, v)
    return v
}
alloc p_val := 7
p_val |> p_push(p_log)
[1, 2] |> p_push(p_log)
emit [with_default(none), n_qq, z_qq, p_int, p_neg, p_flt, p_prec, piped1, piped2, p_log]
`;
    const uri = pathToUri(path.join(dir, 'wave6_ops.omg'));
    ws.open(uri, src);
    const file = ws.get(uri) as FileAnalysis;
    assert.deepEqual(diagnose(ws, file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(file.lex.lineStarts, idx + delta);
    };

    // Type inference for ??, **, and |>
    assert.match((hover(ws, file, posOf('n_qq'))?.contents as { value: string }).value, /global variable · int/);
    assert.match((hover(ws, file, posOf('z_qq'))?.contents as { value: string }).value, /global variable · int/);
    assert.match((hover(ws, file, posOf('with_default'))?.contents as { value: string }).value, /\*\*Returns\*\* string/);
    assert.match((hover(ws, file, posOf('p_int'))?.contents as { value: string }).value, /global variable · int/);
    assert.match((hover(ws, file, posOf('p_neg'))?.contents as { value: string }).value, /global variable · float/);
    assert.match((hover(ws, file, posOf('p_flt'))?.contents as { value: string }).value, /global variable · float/);
    assert.match((hover(ws, file, posOf('piped2'))?.contents as { value: string }).value, /global variable · int/);

    // Operator hover for ??, |>, **
    assert.match((hover(ws, file, posOf('??'))?.contents as { value: string }).value, /Nullish coalescing/);
    assert.match((hover(ws, file, posOf('|>'))?.contents as { value: string }).value, /Pipe/);
    assert.match((hover(ws, file, posOf('**'))?.contents as { value: string }).value, /Exponentiation/);

    // Arity checking through pipe operator (exact compiler error for direct proc, warning for builtin)
    const pipeArityUri = pathToUri(path.join(dir, 'pipe_arity.omg'));
    ws.open(pipeArityUri, ';;;omg\nproc dbl(x) {\n    return x * 2\n}\nemit 5 |> dbl(1)\n');
    assert.deepEqual(
        diagnose(ws, ws.get(pipeArityUri) as FileAnalysis, DEFAULT_DIAGNOSTICS).map((d) => (d.range.start.line + 1) + ' ' + d.code + ' ' + d.severity),
        ['5 arity 1']
    );
    ws.open(pipeArityUri, ';;;omg\nemit "hi" |> length(1)\n');
    assert.deepEqual(
        diagnose(ws, ws.get(pipeArityUri) as FileAnalysis, DEFAULT_DIAGNOSTICS).map((d) => (d.range.start.line + 1) + ' ' + d.code + ' ' + d.severity),
        ['2 builtin-arity 2']
    );
});

test('wave 6: dict comprehensions, list/dict spread, and 3-arg slice steps', () => {
    const src = `;;;omg
alloc k := "outer"
alloc d1 := {a: 1, b: 2}
alloc d2 := {c: 3}
alloc merged := {**d1, extra: 4, **d2}
alloc xs := [1, 2]
alloc joined := [0, *xs, 3, *0..2]
alloc dc1 := {k: length(k) for k in ["a", "bb"]}
alloc dc2 := {f"k{i}": i * i for i in 0..4 if i % 2 == 0}
alloc rev_s := "hello"[::-1]
alloc step_l := joined[::2]
emit [k, merged.a, merged.extra, merged.c, dc1, dc2, rev_s, step_l, joined[1:4:2], joined[::]]
`;
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx + delta);
    };

    // Type inference on dict comp, spread dict, and stepped slices
    assert.match((hover(ws, c.file, posOf('dc1'))?.contents as { value: string }).value, /global variable · dict/);
    assert.match((hover(ws, c.file, posOf('dc2'))?.contents as { value: string }).value, /global variable · dict/);
    assert.match((hover(ws, c.file, posOf('rev_s'))?.contents as { value: string }).value, /global variable · string/);
    assert.match((hover(ws, c.file, posOf('step_l'))?.contents as { value: string }).value, /global variable · list/);
    assert.match((hover(ws, c.file, posOf('{k:', 1))?.contents as { value: string }).value, /comprehension variable · string[\s\S]*dict comprehension/);

    // Spread dict completion merges keys from spread operands
    assert.deepEqual(
        labels(';;;omg\nalloc d1 := {a: 1, b: 2}\nalloc d2 := {c: 3}\nalloc m := {**d1, extra: 4, **d2}\nemit m.|\n').sort(),
        ['a', 'b', 'c', 'extra']
    );

    // Dict comprehension scope isolation: go-to-def, rename, non-leaking, completion
    assert.equal(definition(ws, c.file, posOf('{k:', 1))?.range.start.line, 7);
    assert.equal(definition(ws, c.file, posOf('length(k)', 7))?.range.start.line, 7);
    const renComp = rename(ws, c.file, posOf('{k:', 1), 'word');
    assert.ok(typeof renComp !== 'string');
    assert.deepEqual(renComp.changes?.[c.uri].map((e) => e.range.start.line), [7, 7, 7]);
    assert.deepEqual(problems(';;;omg\nalloc m := {item: 1 for item in ["a"]}\nemit item\n'), ['3 undefined-name 2']);
    assert.ok(labels(';;;omg\nalloc m := {|: 1 for item in ["a"]}\n').includes('item'));
    assert.ok(labels(';;;omg\nalloc m := {item: 1 for item in ["a"] if |}\n').includes('item'));
    assert.ok(!labels(';;;omg\nalloc m := {item: 1 for item in |}\n').includes('item'));

    // Exact compiler syntax errors
    const errOf = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(errOf('emit {1: 2}\n'), 'Invalid dict key');
    assert.equal(errOf('emit xs[1:2:3:4]\n'), "Expected ']' but got ':'");
    assert.equal(errOf('emit xs[:::]\n'), "Unexpected token ':'");
});

test('wave 6: try/finally and destructuring for loops & comprehensions', () => {
    const src = `;;;omg
proc cleanup(pairs) {
    alloc out := []
    try {
        for [a, b] in pairs {
            append(out, a + b)
        }
        for i, [x, _] in pairs {
            append(out, i + x)
        }
        return [u + v for [u, v] in pairs]
    } except e {
        append(out, e)
        return []
    } finally {
        append(out, "done")
    }
}
alloc d_pairs := {a: [1, 2], b: [3, 4]}
alloc d_res := {k: x + y for k, [x, y] in d_pairs if y > 1}
try {
    emit cleanup([[1, 2], [3, 4]])
}
finally {
    emit d_res
}
`;
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0) => positionAt(c.file.lex.lineStarts, src.indexOf(needle) + delta);
    assert.match((hover(ws, c.file, posOf('finally'))?.contents as { value: string }).value, /Cleanup block after `try`/);
    assert.match((hover(ws, c.file, posOf('a + b'))?.contents as { value: string }).value, /for \[a, b\] in pairs/);
    assert.match((hover(ws, c.file, posOf('i + x'))?.contents as { value: string }).value, /for i, \[x, _\] in pairs/);
    assert.match((hover(ws, c.file, posOf('u + v'))?.contents as { value: string }).value, /comprehension variable/);

    // Folding includes finally blocks
    const folds = foldingRanges(c.file);
    assert.ok(folds.some((r) => r.startLine === 14 && r.endLine === 15));

    // Formatting handles `} finally {` and `}\nfinally {` cleanly
    const messyFin = ';;;omg\ntry {\nemit 1\n} except e {\nemit e\n} finally {\nemit 2\n}\n';
    const tidyFin = ';;;omg\ntry {\n    emit 1\n} except e {\n    emit e\n} finally {\n    emit 2\n}\n';
    assert.equal(formatted(messyFin), tidyFin);
    assert.equal(formatted(tidyFin), tidyFin);

    // Completion after `}` includes `finally`; destructured for/comp completion
    assert.ok(labels(';;;omg\ntry {\n    emit 1\n}\n|\n').includes('finally'));
    assert.deepEqual(labels(';;;omg\nfor [a, |]\n'), []);
    assert.deepEqual(labels(';;;omg\nfor [a, b] |\n'), ['in']);
    assert.deepEqual(labels(';;;omg\nfor i, [a, b] |\n'), ['in']);
    const compLabels = labels(';;;omg\nalloc ys := [| for [alpha, _] in pairs]\n');
    assert.ok(compLabels.includes('alpha'));
    assert.ok(!compLabels.includes('_'));

    // Bare `try` without `except` or `finally` rejected with exact compiler error
    assert.equal(
        new FileAnalysis('file:///t.omg', 'try { emit 1 }\n').syntaxErrors[0]?.message,
        "Expected 'except' or 'finally' after 'try' block"
    );
});

// ---- First-Class OOP LSP features ------------------------------------------

test('OOP: classes, inheritance, self, super, static, is, callable objects & cross-file exports', () => {
    const modelsPath = path.join(dir, 'models.omg');
    const modelsUri = pathToUri(modelsPath);
    const MODELS = `;;;omg
# A named box.
class Box {
    static alloc TAG := "box"
    alloc weight := 1

    # Create a box.
    # @param label display name
    proc init(label) {
        self.label := label
    }

    proc describe() {
        return f"{Box.TAG}:{self.label}"
    }
}
`;
    fs.writeFileSync(modelsPath, MODELS);

    const src = `;;;omg
import "./models.omg" as models

proc make_default_dog() {
    return Dog("Fido", "Beagle")
}

# Base animal class.
class Animal {
    alloc species := "unknown"
    static alloc count := 0

    proc init(name) {
        self.name := name
        Animal.count += 1
    }

    proc speak() {
        return f"{self.name} speaks"
    }

    proc describe() {
        return f"[{self.species}] {self.speak()}"
    }

    static proc kingdom() {
        return "Animalia"
    }
}

class Dog extends Animal {
    alloc species := "canine"

    proc init(name, breed) {
        super.init(name)
        self.breed := breed
    }

    proc speak() {
        return super.speak() + f" ({self.breed})"
    }

    proc make_cb() {
        return proc() {
            return f"{super.speak()}:{self.breed}"
        }
    }
}

class Scaler {
    proc init(factor) {
        self.factor := factor
    }

    proc __call__(x) {
        return x * self.factor
    }
}

alloc rex := Dog("Rex", "Corgi")
alloc fido := make_default_dog()
alloc is_a := rex is Animal
alloc is_not_s := rex is not Scaler
alloc dbl := Scaler(2)
alloc box := models.Box("gift")
emit [rex.describe(), fido.speak(), Animal.count, Dog.kingdom(), is_a, is_not_s, dbl(5), box.describe(), models.Box.TAG]
`;
    const c = cursor(src);
    assert.deepEqual(diagnose(ws, c.file, DEFAULT_DIAGNOSTICS), []);

    const posOf = (needle: string, delta = 0, nth = 1) => {
        let idx = -1;
        for (let k = 0; k < nth; k++) idx = src.indexOf(needle, idx + 1);
        assert.ok(idx >= 0, needle);
        return positionAt(c.file.lex.lineStarts, idx + delta);
    };

    // Hover on class, instance, method, field, static, super, is, keywords
    assert.match((hover(ws, c.file, posOf('class Animal', 6))?.contents as { value: string }).value, /Base animal class\.[\s\S]*\*\*Constructor\*\* `Animal\(name\)`[\s\S]*\*\*Fields\*\* `species`[\s\S]*\*\*Static\*\* `count`/);
    assert.match((hover(ws, c.file, posOf('alloc rex', 6))?.contents as { value: string }).value, /global variable · Dog/);
    assert.match((hover(ws, c.file, posOf('rex.describe', 4))?.contents as { value: string }).value, /proc describe\(\)[\s\S]*method of `Animal`[\s\S]*\*\*Returns\*\* string/);
    assert.match((hover(ws, c.file, posOf('self.species', 5))?.contents as { value: string }).value, /alloc species := "unknown"[\s\S]*field of `Animal` · string/);
    assert.match((hover(ws, c.file, posOf('super.speak', 6))?.contents as { value: string }).value, /proc speak\(\)[\s\S]*method of `Animal`/);
    assert.match((hover(ws, c.file, posOf('Animal.count', 7))?.contents as { value: string }).value, /static alloc count := 0[\s\S]*static field of `Animal` · int/);
    assert.match((hover(ws, c.file, posOf('Dog.kingdom', 4))?.contents as { value: string }).value, /static proc kingdom\(\)[\s\S]*static method of `Animal`/);
    assert.match((hover(ws, c.file, posOf('is_a'))?.contents as { value: string }).value, /global variable · bool/);
    assert.match((hover(ws, c.file, posOf('is_not_s'))?.contents as { value: string }).value, /global variable · bool/);
    assert.match((hover(ws, c.file, posOf('box.describe', 4))?.contents as { value: string }).value, /method of `Box` · models\.omg/);
    assert.match((hover(ws, c.file, posOf('extends'))?.contents as { value: string }).value, /Inherits fields, methods/);
    assert.match((hover(ws, c.file, posOf('is Animal'))?.contents as { value: string }).value, /instance of a class/);

    // Go-to-definition (same-file & cross-file)
    assert.equal(definition(ws, c.file, posOf('rex.describe', 4))?.range.start.line, 21);
    assert.equal(definition(ws, c.file, posOf('super.speak', 6))?.range.start.line, 17);
    assert.equal(definition(ws, c.file, posOf('super.init', 6))?.range.start.line, 12);
    assert.equal(definition(ws, c.file, posOf('Animal.count', 7))?.range.start.line, 10);
    assert.equal(definition(ws, c.file, posOf('self.species', 5))?.range.start.line, 9);
    assert.equal(definition(ws, c.file, posOf('models.Box(', 7))?.uri, modelsUri);
    assert.equal(definition(ws, c.file, posOf('box.describe', 4))?.uri, modelsUri);

    // Rename class and method
    const renCls = rename(ws, c.file, posOf('class Scaler', 6), 'Multiplier');
    assert.ok(typeof renCls !== 'string');
    assert.equal(renCls.changes?.[c.uri].length, 3);
    const renMeth = rename(ws, c.file, posOf('proc describe', 5), 'summary');
    assert.ok(typeof renMeth !== 'string');
    assert.deepEqual(renMeth.changes?.[c.uri].map((e) => e.range.start.line), [21, 65]);

    // Document symbols (class + child fields & methods), workspace symbols, folding, semantic tokens
    const outline = documentSymbols(c.file);
    const animalSym = outline.find((s) => s.name === 'Animal');
    assert.ok(animalSym);
    assert.deepEqual(animalSym.children?.map((ch) => ch.name), ['species', 'count', 'init', 'speak', 'describe', 'kingdom']);
    assert.ok(workspaceSymbols(ws, 'Box').some((s) => s.name === 'Box'));
    assert.ok(foldingRanges(c.file).some((r) => r.startLine === 8 && r.endLine === 27));
    const semData = semanticTokens(c.file);
    assert.ok(semData.length > 0 && semData.length % 5 === 0);
    // Verify class token type is emitted for `Animal`
    const srcLines = src.split('\n');
    const semMap = new Map<string, string>();
    let sl = 0;
    let sc = 0;
    for (let i = 0; i < semData.length; i += 5) {
        sl += semData[i];
        sc = semData[i] === 0 ? sc + semData[i + 1] : semData[i + 1];
        semMap.set((sl + 1) + ':' + srcLines[sl].substr(sc, semData[i + 2]), TOKEN_TYPES[semData[i + 3]]);
    }
    assert.equal(semMap.get('9:Animal'), 'class');
    assert.equal(semMap.get('18:speak'), 'method');
    assert.equal(semMap.get('10:species'), 'property');

    // Completion: class header, class body, static, self., super., Cls., inst.
    assert.deepEqual(labels(';;;omg\nclass Dog |\n'), ['extends']);
    assert.deepEqual(labels(';;;omg\nclass Foo {\n    |\n}\n'), ['alloc', 'proc', 'static']);
    assert.deepEqual(labels(';;;omg\nclass Foo {\n    static |\n}\n'), ['alloc', 'proc']);
    assert.deepEqual(
        labels(';;;omg\nclass A {\n    static alloc N := 1\n    static proc make() { return 0 }\n}\nemit A.|\n').sort(),
        ['N', 'make']
    );
    assert.deepEqual(
        labels(';;;omg\nclass A {\n    alloc x := 1\n    proc init(y) { self.y := y }\n    proc get() { return self.| }\n}\n').sort(),
        ['get', 'x', 'y']
    );
    assert.deepEqual(
        labels(';;;omg\nclass A {\n    proc init() {}\n    proc speak() { return "a" }\n}\nclass B extends A {\n    proc speak() { return super.| }\n}\n').sort(),
        ['init', 'speak']
    );
    const inInstMethod = labels(';;;omg\nclass A {}\nclass B extends A {\n    proc f() {\n        |\n    }\n}\n');
    assert.ok(inInstMethod.includes('self') && inInstMethod.includes('super'));
    const inStaticMethod = labels(';;;omg\nclass A {}\nclass B extends A {\n    static proc f() {\n        |\n    }\n}\n');
    assert.ok(!inStaticMethod.includes('self') && !inStaticMethod.includes('super'));
    assert.deepEqual(
        labels(';;;omg\nimport "./models.omg" as models\nalloc b := models.Box("x")\nemit b.|\n').sort(),
        ['describe', 'label', 'weight']
    );

    // Signature help on class constructor, super.init, and callable instance (__call__)
    const sCtor = cursor(';;;omg\nimport "./models.omg" as models\nalloc b := models.Box(|)\n');
    assert.equal(signatureHelp(ws, sCtor.file, sCtor.pos)?.signatures[0].label, 'Box(label)');
    const sSuper = cursor(';;;omg\nclass A {\n    proc init(a, b) {}\n}\nclass B extends A {\n    proc init() {\n        super.init(1, |)\n    }\n}\n');
    const shSuper = signatureHelp(ws, sSuper.file, sSuper.pos);
    assert.equal(shSuper?.signatures[0].label, 'init(a, b)');
    assert.equal(shSuper?.activeParameter, 1);
    const sCall = cursor(';;;omg\nclass M {\n    proc __call__(x, y) { return x + y }\n}\nalloc m := M()\nemit m(1, |)\n');
    assert.equal(signatureHelp(ws, sCall.file, sCall.pos)?.signatures[0].label, 'm(x, y)');

    // Diagnostics for invalid OOP usages (exact compiler error messages!)
    const synErr = (code: string) => new FileAnalysis('file:///t.omg', code).syntaxErrors[0]?.message;
    assert.equal(synErr('class A { proc f() { self := 1 } }\n'), "Cannot reassign 'self'");
    assert.equal(synErr('class A { proc f() { self += 1 } }\n'), "Cannot reassign 'self'");
    assert.equal(synErr('class A { proc f() { emit super } }\n'), "Expected '.' after 'super'");
    assert.equal(synErr('class A { proc f() { emit super. } }\n'), "Expected method name after 'super.'");
    assert.equal(synErr('class A { proc f() { emit super.foo } }\n'), "Expected '(' after 'super.foo'");
    assert.equal(synErr('class A { alloc x := 1\n alloc x := 2 }\n'), "Duplicate field 'x' in class 'A'");
    assert.equal(synErr('class A { proc f() {}\n proc f() {} }\n'), "Duplicate method 'f' in class 'A'");
    assert.equal(synErr('class A { alloc f := 1\n proc f() {} }\n'), "Duplicate member 'f' in class 'A'");
    assert.equal(synErr('class A { static alloc x := 1\n static alloc x := 2 }\n'), "Duplicate static field 'x' in class 'A'");
    assert.equal(synErr('class A { static proc f() {}\n static proc f() {} }\n'), "Duplicate static method 'f' in class 'A'");
    assert.equal(synErr('class A { static alloc f := 1\n static proc f() {} }\n'), "Duplicate static member 'f' in class 'A'");
    assert.equal(synErr('class A { emit 1 }\n'), "Only 'alloc', 'proc', and 'static' declarations are allowed in a class body");
    assert.equal(synErr('class A { static emit 1 }\n'), "Expected 'alloc' or 'proc' after 'static' in class body");

    // Semantic OOP errors: self/super outside instance method, super without extends, duplicate top-level class, wrong ctor arity
    assert.deepEqual(problems(';;;omg\nemit self\n'), ['2 self-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nclass A {\n    static proc f() { return self }\n}\n'), ['3 self-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nclass A {\n    static alloc x := self\n}\n'), ['3 self-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nemit super.foo()\n'), ['2 super-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nclass A {}\nclass B extends A {\n    static proc f() { return super.foo() }\n}\n'), ['4 super-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nclass A {}\nclass B extends A {\n    alloc x := super.foo()\n}\n'), ['4 super-outside-method 1']);
    assert.deepEqual(problems(';;;omg\nclass A {\n    proc f() { return super.foo() }\n}\n'), ['3 super-without-parent 1']);
    assert.deepEqual(problems(';;;omg\nclass A {}\nclass A {}\n'), ['3 duplicate-alloc 1']);
    assert.deepEqual(problems(';;;omg\nproc f() {}\nproc f() {}\nf()\n'), ['3 duplicate-alloc 1']);
    assert.deepEqual(problems(';;;omg\nif true { proc f() {} }\nproc f() {}\nf()\n'), ['3 redefined 2']);
    assert.deepEqual(problems(';;;omg\nimport "./models.omg" as models\nalloc b := models.Box()\nemit b\n'), ['3 arity 2']);
});

test('errors with kinds', () => {
    const src = `;;;omg
proc port(settings) {
    try {
        return int(settings.port)
    } except _: KeyError || IndexError {
        raise("ConfigError", "no port")
    } except why: TypeError {
        emit why
        raise()
    } except other {
        return other
    }
    finally {
        emit "read"
    }
}
emit port({port: "80"})
`;
    // cursor() takes the first bar out.
    const { file } = cursor(src);
    const known = src.replace('KeyError || IndexError', 'KeyError');
    assert.deepEqual(diagnose(ws, file, DEFAULT_DIAGNOSTICS), []);
    // Every block folds.
    assert.deepEqual(foldingRanges(file).map((r) => r.startLine).sort((a, b) => a - b), [1, 2, 4, 6, 9, 12]);
    assert.deepEqual(labels(known + 'try { } except e: |').slice(0, 3), ['ConfigError', 'RuntimeError', 'SyntaxError']);
    const second = cursor(known + 'try { } except e: KeyError || ');
    const behind = { line: second.pos.line, character: second.pos.character + 2 };
    assert.ok(completion(ws, second.file, behind).some((i) => i.label === 'ConfigError'));
    assert.ok(!labels(known + 'emit true ? 1 : |').includes('ConfigError'));
    const at = positionAt(file.lex.lineStarts, file.text.indexOf('raise('));
    assert.match((hover(ws, file, at)?.contents as { value: string }).value, /raise\(kind, message\)/);

    const first = (code: string) => {
        const c = cursor(';;;omg\n' + code + '\n');
        return diagnose(ws, c.file, DEFAULT_DIAGNOSTICS)[0]?.message ?? '';
    };
    assert.match(first('try { } except KeyError { }'), /'except KeyError' takes every error .* write 'except err: KeyError'/);
    assert.match(first('try { } except a { } except b: KeyError { }'), /Nothing is left for this 'except'/);
    assert.match(first('try { } except a: { }'), /Expected the name of a kind of error/);
    assert.match(first('raise("no good", "x")'), /The kind of an error is a name/);
    assert.match(first('raise("Bad", "x", 1)'), /takes a kind and a message/);
    assert.match(first('panic("x", 1)'), /takes one message/);
    assert.equal(first('raise()'), '');
});

test('types: read, resolved, shown and used', () => {
    const src = `;;;omg
class Dog {
    alloc name := "Rex"

    proc bark(times: Int): String {
        return self.name + times
    }
}

# Finds one.
# @param dogs all of them
proc find(dogs: [Dog], name: String?): Dog? {
    for d in dogs {
        if d.name == name {
            return d
        }
    }
    return none
}

alloc pack: [Dog] := [Dog()]
alloc best: Dog? := find(pack, "Rex")
emit best.name
`;
    const { file, uri } = cursor(src);
    assert.deepEqual(diagnose(ws, file, DEFAULT_DIAGNOSTICS).filter((d) => d.severity !== 4), []);
    const pos = (needle: string, delta = 0) => positionAt(file.lex.lineStarts, src.indexOf(needle) + delta);
    const text = (needle: string, delta = 0) => (hover(ws, file, pos(needle, delta))?.contents as { value: string } | undefined)?.value ?? '';
    assert.match(text('find(pack'), /proc find\(dogs: \[Dog\], name: String\?\): Dog\?/);
    assert.match(text('best.name'), /alloc best: Dog\? := /);
    // The class in a type is the class: five uses and its declaration.
    assert.equal(references(ws, file, pos('Dog {'), true).length, 6);
    assert.ok(rename(ws, file, pos('[Dog], name', 1), 'Hound'));

    const head = src + 'alloc other := pack[0]\n';
    for (const [code, found] of [['best.|', 'bark'], ['other.|', 'bark'], ['alloc found := find(pack, none)\nfound.|', 'bark'],
        ['proc walk(d: Dog?) { d.| }', 'bark'], ['for each in pack { each.| }', 'bark']]) {
        assert.ok(labels(head + code + '\n').includes(found), code);
    }
    const sig = cursor(src + 'find(|)\n');
    const help = signatureHelp(ws, sig.file, sig.pos)!;
    assert.equal(help.signatures[0].label, 'find(dogs: [Dog], name: String?)');
    ws.close(uri);
});

test('types: what is wrong is said as the compiler says it', () => {
    const first = (code: string) => {
        const { file } = cursor(';;;omg\n' + code + '\n');
        return diagnose(ws, file, DEFAULT_DIAGNOSTICS)[0]?.message ?? '';
    };
    assert.match(first('alloc x: int := 1'), /There is no type 'int'. It is called 'Int'/);
    assert.match(first('alloc x: none := 1'), /There is no type 'none'. It is called 'None'/);
    assert.match(first('proc f(x: ) { }'), /Expected a type/);
    assert.match(first('class A { alloc x: Int := 1 }'), /fields of a class cannot have types/);
    assert.match(first('proc f(x := 1, y) { }'), /'y' needs a default value too/);
    assert.match(first('alloc x: Hat := none'), /'Hat' is not defined/);
});

test('defer: what the compiler takes and refuses', () => {
    const says = (text: string): string[] => {
        const a = new FileAnalysis('file:///defer.omg', ';;;omg\n' + text);
        const all = [...a.syntaxErrors, ...a.diagnostics.filter((d) => d.severity === 'error')];
        return all.map((e) => e.message.replace(/^SyntaxError: /, ''));
    };
    assert.deepEqual(says('proc f(x) {\n    alloc h := x\n    defer emit h\n    loop x > 0 {\n        defer { for i in 0..2 { break } }\n        x -= 1\n    }\n    return h\n}\ndefer f(1)\nemit f(2)\n'), []);
    assert.deepEqual(says('alloc defer := [1]\nemit defer\ndefer[0] := 2\ndefer := 3\n'), []);
    const nothing = "Nothing follows this 'defer' in its block, so it would run at once";
    assert.deepEqual(says('proc f(x) { if x { defer emit 1 }\nemit 2 }\n'), [nothing]);
    assert.deepEqual(says('emit 1\ndefer emit 2\n\n# end\n'), [nothing]);
    assert.deepEqual(says('proc f() { defer { return 1 }\nemit 2 }\n'), ["'return' cannot lead out of a 'defer'"]);
    assert.deepEqual(says('loop true { defer { if true { break } }\nemit 2 }\n'), ["'break' cannot lead out of a 'defer'"]);
    assert.deepEqual(says('for i in 0..2 { defer { continue }\nemit 2 }\n'), ["'continue' cannot lead out of a 'defer'"]);
    assert.deepEqual(says('defer alloc x := 1\nemit 2\n'), ["'alloc' cannot be deferred"]);
    assert.deepEqual(says('defer defer emit 1\nemit 2\n'), ["'defer' cannot be deferred"]);
    assert.deepEqual(says('proc f() { defer emit 1\n'), ["Unexpected token '<eof>'"]);
});
