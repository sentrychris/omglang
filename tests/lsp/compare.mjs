// The same questions to this server and to the one of the VS Code extension
// (vscode/server/src), on many files and at many places. A developer runs it after
// a change to one of them; the suite does not need it.
//
//     cd vscode && npm ci && npm run build && cd ..
//     omg --build tools/lsp/lsp.omg /tmp/omg-lsp
//     node tests/lsp/compare.mjs /tmp/omg-lsp [--files N] [--places N] [--broken] [--seed N] [--only METHOD]
//         [--slow MS] [--show N] [--keep FOLDER] [PATH]...
//
// It prints every difference that is not one of those that are meant (see `meant`).

import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

class Client {
    constructor(command, args) {
        this.proc = spawn(command, args, { stdio: ['pipe', 'pipe', 'inherit'] });
        this.pieces = Buffer.alloc(0);
        this.next = 1;
        this.waiting = new Map();
        this.problems = new Map();
        this.took = {};
        this.proc.stdout.on('data', (chunk) => this.hear(chunk));
        this.proc.on('exit', (code) => { this.gone = true; for (const w of this.waiting.values()) w({ error: 'gone ' + code }); });
    }
    hear(chunk) {
        this.pieces = Buffer.concat([this.pieces, chunk]);
        for (;;) {
            const head = this.pieces.indexOf('\r\n\r\n');
            if (head < 0) return;
            const size = Number(/Content-Length: (\d+)/i.exec(this.pieces.subarray(0, head).toString())[1]);
            if (this.pieces.length < head + 4 + size) return;
            const m = JSON.parse(this.pieces.subarray(head + 4, head + 4 + size).toString());
            this.pieces = this.pieces.subarray(head + 4 + size);
            if (m.method === undefined) {
                this.waiting.get(m.id)?.(m.error !== undefined ? { error: m.error.code } : m.result);
                this.waiting.delete(m.id);
            } else if (m.id !== undefined) {
                this.write({ jsonrpc: '2.0', id: m.id, result: m.method === 'workspace/configuration' ? [null] : null });
            } else if (m.method === 'textDocument/publishDiagnostics') {
                this.problems.set(m.params.uri, m.params.diagnostics);
                this.heard = performance.now();
            }
        }
    }
    write(m) {
        if (this.gone) return;
        const b = Buffer.from(JSON.stringify(m));
        this.proc.stdin.write(`Content-Length: ${b.length}\r\n\r\n`);
        this.proc.stdin.write(b);
    }
    async ask(method, params) {
        const id = this.next++;
        const from = performance.now();
        const out = await new Promise((resolve) => { this.waiting.set(id, resolve); this.write({ jsonrpc: '2.0', id, method, params }); });
        (this.took[method] ??= []).push(performance.now() - from);
        return out;
    }
    tell(method, params) { this.write({ jsonrpc: '2.0', method, params }); }
}

// --- what is asked ---

let seed = 1;
const random = (n) => { seed = (seed * 1103515245 + 12345) % 2147483648; return Math.floor(seed / 65536) % n; };

const options = { files: 100, places: 20, broken: false, only: '', show: 40, slow: 1000 };
const paths = [];
let program = '';
const argv = process.argv.slice(2);
for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--broken') options.broken = true;
    else if (argv[i] === '--seed') seed = Number(argv[++i]);
    else if (argv[i].startsWith('--')) { const k = argv[i].slice(2); options[k] = k === 'only' || k === 'keep' ? argv[++i] : Number(argv[++i]); }
    else if (program === '') program = argv[i];
    else paths.push(path.resolve(argv[i]));
}

let files = paths;
if (files.length === 0) {
    const all = execFileSync('git', ['ls-files', '*.omg'], { cwd: ROOT }).toString().trim().split('\n').map((f) => path.join(ROOT, f));
    files = [];
    for (let i = 0; i < options.files; i++) files.push(all[random(all.length)]);
    files = [...new Set(files)];
}

function spoil(text) {
    for (let n = 1 + random(3); n > 0; n--) {
        const at = random(text.length + 1);
        const what = random(4);
        if (what === 0) text = text.slice(0, at) + text.slice(at + 1 + random(12));
        else if (what === 1) text = text.slice(0, at) + ['(', ')', '{', '}', '"', '.', ',', ':=', ' alloc ', '\n', '[', 'f"', '# '][random(13)] + text.slice(at);
        else if (what === 2) text = text.slice(0, at) + '\n' + ['proc f(', 'x.', 'foo(', 'if a', 'alloc x := ', 'emit y.z', 'class A {'][random(7)] + '\n' + text.slice(at);
        else { const to = random(text.length + 1); text = text.slice(0, at) + text.slice(to, to + random(30)) + text.slice(at); }
    }
    return text;
}

// --- how answers are compared ---

// One text for the same thing, whatever the order of its keys.
const sorted = (v) => (Array.isArray(v) ? v.map(sorted) : v && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, sorted(v[k])])) : v);
const strip = (v) => JSON.stringify(sorted(v));
const bySelf = (list) => [...new Set(list.map(strip))].sort();
const place = (l) => l && { uri: decodeURIComponent(l.uri), range: l.range };

const text = (c) => (typeof c === 'string' ? c : c?.value ?? '');
const same = {
    'textDocument/hover': (r) => r && { text: text(r.contents), range: r.range },
    'textDocument/completion': (r) => (Array.isArray(r) ? r : r?.items ?? []).map((i) => `${i.label}|${i.kind}|${i.detail ?? ''}|${i.sortText}|${i.textEdit ? strip(i.textEdit) : ''}`).sort(),
    'textDocument/signatureHelp': (r) => r && { ...r, signatures: r.signatures.map((s) => ({ label: s.label, doc: text(s.documentation), params: (s.parameters ?? []).map((p) => [p.label, text(p.documentation)]) })) },
    'textDocument/definition': (r) => place(r),
    'textDocument/references': (r) => bySelf((r ?? []).map(place)),
    'textDocument/documentHighlight': (r) => bySelf(r ?? []),
    'textDocument/prepareRename': (r) => r,
    'textDocument/rename': (r) => r && (r.error ? r : Object.entries(r.changes ?? {}).map(([u, e]) => [decodeURIComponent(u), bySelf(e)]).sort()),
    'textDocument/documentSymbol': (r) => r,
    'textDocument/foldingRange': (r) => bySelf(r ?? []),
    'textDocument/documentLink': (r) => (r ?? []).map((l) => ({ ...l, target: decodeURIComponent(l.target) })),
    'textDocument/semanticTokens/full': (r) => (r?.data ?? []).join(' ')
};
const AT = ['textDocument/hover', 'textDocument/completion', 'textDocument/signatureHelp', 'textDocument/definition', 'textDocument/documentHighlight', 'textDocument/prepareRename'];
const WIDE = ['textDocument/references', 'textDocument/rename'];
const WHOLE = ['textDocument/documentSymbol', 'textDocument/foldingRange', 'textDocument/documentLink', 'textDocument/semanticTokens/full'];

let asked = 0;
let different = 0;
let told = 0;
const kinds = {};
// In a text that is broken the other server often knows nothing: with --broken
// only what it does know and this one does not is of interest.
const loses = (a, b) => (Array.isArray(b) ? b.some((v) => !(a ?? []).some((o) => strip(o) === strip(v))) : b && (!a || strip(a) !== strip(b)));
function report(method, file, at, a, b) {
    if (options.broken && !loses(a, b)) return;
    different++;
    kinds[method] = (kinds[method] ?? 0) + 1;
    if (different > options.show) return;
    console.log(`--- ${method} ${file}${at ? ':' + (at.line + 1) + ':' + (at.character + 1) : ''}`);
    if (Array.isArray(a) && Array.isArray(b)) {
        const x = a.map(strip), y = b.map(strip);
        console.log('  only here:  ', x.filter((v) => !y.includes(v)).slice(0, 4).join('\n               ').slice(0, 600));
        console.log('  only there: ', y.filter((v) => !x.includes(v)).slice(0, 4).join('\n               ').slice(0, 600));
    } else {
        const x = strip(a) ?? '', y = strip(b) ?? '';
        let i = 0;
        while (i < x.length && x[i] === y[i]) i++;
        console.log('  here:  ', x.slice(Math.max(0, i - 60), i + 200));
        console.log('  there: ', y.slice(Math.max(0, i - 60), i + 200));
    }
}

// --- the comparison ---

// What this server does otherwise on purpose is taken out of both answers.
const FITTING = /^(elif|else|except|finally)\|/;
function meant(method, a, b) {
    if (method === 'textDocument/completion') {
        // The other one says of `proc` that it has no defaults, and offers `else` anywhere.
        // `as` and `in` have no words there. Folders are sorted here with their slash.
        const kept = (list, other) => list.filter((i) => !/^(proc|as|in)\|14\|/.test(i) && !(FITTING.test(i) && !other.includes(i))).map((i) => i.replace(/^(.*\/\|19\|.*)\/\|\{/, '$1|{').replace('..|{', '|{'));
        return [kept(a, b), kept(b, a)];
    }
    if (method === 'textDocument/hover' && a && b) {
        // Newer words about `proc` and about raw mode; keys of a dict in any order.
        // Where a variable of a comprehension is known is said in other words.
        if (/\*comprehension variable/.test(a.text)) return [a.range, b.range];
        if (/^```omg\n(proc name\(|__\w+\()/.test(a.text)) return [a.range, b.range];
        const alike = (h) => ({ ...h, text: h.text.replace(/Keys: (.*)/, (_, k) => k.split(', ').sort().join(', ')) });
        return [alike(a), alike(b)];
    }
    if (method === 'textDocument/documentSymbol') {
        const plain = (list) => list.map((s) => ({ ...s, children: plain(s.children ?? []) }));
        return [plain(a), plain(b)];
    }
    return [a, b];
}

const ours = new Client(program, []);
const theirs = new Client('node', [path.join(ROOT, 'vscode/out/server.js'), '--stdio']);
const start = { processId: process.pid, rootUri: 'file://' + ROOT, workspaceFolders: null, capabilities: {} };
await Promise.all([ours, theirs].map((c) => c.ask('initialize', start)));
for (const c of [ours, theirs]) c.tell('initialized', {});

// The text of a file, or what is left of it.
const texts = new Map();
function read(file) {
    if (!texts.has(file)) {
        const source = fs.readFileSync(file, 'utf8');
        texts.set(file, options.broken ? spoil(source) : source);
        if (options.keep) fs.mkdirSync(options.keep, { recursive: true });
        if (options.keep) fs.writeFileSync(path.join(options.keep, path.basename(file)), texts.get(file));
    }
    return texts.get(file);
}

for (const file of options.only === 'problems' ? [] : files) {
    const name = path.relative(ROOT, file);
    const source = read(file);
    const uri = 'file://' + file;
    for (const c of [ours, theirs]) c.tell('textDocument/didOpen', { textDocument: { uri, languageId: 'omg', version: 1, text: source } });
    const lines = source.split('\n');
    const words = [...source.matchAll(/[A-Za-z_][A-Za-z0-9_]*|"[^"\n]*"|[^\sA-Za-z0-9_]+/g)];
    const places = [];
    for (let n = 0; n < options.places; n++) {
        const w = words.length > 0 && random(4) > 0 ? words[random(words.length)] : undefined;
        const at = w ? w.index + random(w[0].length + 1) : random(source.length + 1);
        const before = source.slice(0, at).split('\n');
        places.push({ line: before.length - 1, character: before[before.length - 1].length });
    }
    const compare = async (method, params, at) => {
        if (options.only !== '' && !method.endsWith(options.only)) return;
        const [a, b] = await Promise.all([ours, theirs].map((c) => c.ask(method, { textDocument: { uri }, ...params })));
        const took = ours.took[method].at(-1);
        if (took >= options.slow) console.log(`slow: ${method} ${name}${at ? ':' + (at.line + 1) + ':' + (at.character + 1) : ''} ${took.toFixed(0)} ms`);
        asked++;
        const [x, y] = meant(method, same[method](a), same[method](b));
        if (strip(x) !== strip(y)) report(method, name, at, x, y);
    };
    for (const method of WHOLE) await compare(method, {});
    for (const position of places) {
        for (const method of AT) await compare(method, { position }, position);
        if (random(10) === 0) for (const method of WIDE) await compare(method, { position, context: { includeDeclaration: random(2) === 0 }, newName: 'a_new_name' }, position);
    }
    await new Promise((r) => setTimeout(r, 0));
    for (const c of [ours, theirs]) c.tell('textDocument/didClose', { textDocument: { uri } });
    if (ours.gone) { console.log('our server has died'); break; }
}

// What is wrong with the files. Several are open at once, and nothing is asked
// until neither server has anything more to say.
const problem = (d) => ({ range: d.range, severity: d.severity, code: d.code, message: d.message.replace(/\nHint: .*/s, '').replace(/\n.*/s, '') });
if (options.only === '' || options.only === 'problems') {
    for (let i = 0; i < files.length; i += 20) {
        const some = files.slice(i, i + 20).map((file) => ({ name: path.relative(ROOT, file), uri: 'file://' + file, source: read(file) }));
        for (const c of [ours, theirs]) {
            c.problems.clear();
            c.heard = performance.now();
            for (const f of some) c.tell('textDocument/didOpen', { textDocument: { uri: f.uri, languageId: 'omg', version: 1, text: f.source } });
        }
        do await new Promise((r) => setTimeout(r, 100));
        while (Math.min(performance.now() - ours.heard, performance.now() - theirs.heard) < 700 || some.some((f) => !theirs.problems.has(f.uri)) && !ours.gone);
        for (const f of some) {
            asked++;
            const of = (c) => (c.problems.get(f.uri) ?? []).filter((d) => d.code !== 'kinds').map(problem);
            let [a, b] = [of(ours), of(theirs)];
            told += b.length;
            // A text that is no program: the other one says only what the compiler would
            // say, which has to be among the errors that are found here.
            const first = b.find((d) => d.code === 'syntax');
            if (first) [a, b] = [a.some((d) => strip(d) === strip(first)) ? [first] : a.filter((d) => d.code === 'syntax'), [first]];
            // What a file that is no program itself does not have is not said here.
            else if (options.broken) b = b.filter((d) => d.code !== 'unknown-member' || a.some((o) => strip(o) === strip(d)));
            if (strip(bySelf(a)) !== strip(bySelf(b))) report('problems', f.name, undefined, a, b);
        }
        for (const c of [ours, theirs]) for (const f of some) c.tell('textDocument/didClose', { textDocument: { uri: f.uri } });
    }
}

console.log(`${files.length} files, ${asked} questions, ${different} answers differ, ${told} problems`, kinds);
const mean = (list) => (list.reduce((a, b) => a + b, 0) / list.length).toFixed(1);
for (const m of Object.keys(ours.took)) console.log(`  ${m.padEnd(38)} ${mean(ours.took[m]).padStart(7)} ms here, ${mean(theirs.took[m]).padStart(7)} there, at most ${Math.max(...ours.took[m]).toFixed(0)} and ${Math.max(...theirs.took[m]).toFixed(0)}`);
for (const c of [ours, theirs]) { await c.ask('shutdown', null); c.tell('exit'); }
