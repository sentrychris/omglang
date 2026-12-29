// tools/lsp/make_words.mjs: makes words.omg, the text about builtins,
// keywords and operators that the language server shows.
//
//     node tools/lsp/make_words.mjs          # writes tools/lsp/words.omg
//     node tools/lsp/make_words.mjs --check  # is it up to date?
//
// The text is kept in one place, vscode/server/src/builtins.ts and
// language.ts, where the tests of the extension run every example. Only
// who changes those files needs Node (22.6 or later); what comes out is
// committed. words.omg remembers the checksums of the two files, and
// tests/lsp.sh fails when they have changed since.

import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const SOURCES = ['builtins', 'language'];
const DIR = join(HERE, '..', '..', 'vscode', 'server', 'src');
const OUT = join(HERE, 'words.omg');

// What those files say that has not been true for a while. An entry whose
// text is not found any more stops the program: then it can go.
const CORRECTIONS = [
    ['proc', 'Parameters have no defaults, and a call must pass exactly as many arguments. ',
        'A parameter can have a value for calls that leave it out: `proc f(a, b := 10)`. All others have to be given. '],
    ['proc', 'proc name(a, b) { ... }', 'proc name(a, b := value) { ... }']
];

const temporary = mkdtempSync(join(tmpdir(), 'omg-words-'));
const sums = [];
const modules = [];
try {
    for (const name of SOURCES) {
        const text = readFileSync(join(DIR, name + '.ts'), 'utf8').replace(/\r\n/g, '\n');
        sums.push(createHash('sha256').update(text).digest('hex'));
        const file = join(temporary, name + '.mjs');
        writeFileSync(file, stripTypeScriptTypes(text));
        modules.push(await import(pathToFileURL(file).href));
    }
} finally {
    rmSync(temporary, { recursive: true });
}
const [builtins, language] = modules;

const quoted = (s) => '"' + s.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n') + '"';
const list = (xs) => '[' + xs.join(', ') + ']';
const entry = (pairs, indent) => {
    const lines = pairs.filter(([, v]) => v !== undefined).map(([k, v]) => indent + '    ' + k + ': ' + v);
    return '{\n' + lines.join(',\n') + '\n' + indent + '}';
};
const text = (s) => (s === undefined ? undefined : quoted(s));

const callable = (b) => entry([
    ['name', quoted(b.name)],
    ['category', quoted(b.category)],
    ['signatures', list(b.signatures.map(quoted))],
    ['params', list(b.params.map((p) => list([quoted(p.name), quoted(p.doc)])))],
    ['least', b.minArgs],
    ['most', b.maxArgs],
    ['summary', quoted(b.summary)],
    ['details', text(b.details) ?? 'none'],
    ['returns', text(b.returns) ?? 'none'],
    ['type', text(b.returnType) ?? 'none'],
    ['raises', list((b.raises ?? []).map(quoted))],
    ['example', text(b.example) ?? 'none'],
    ['platform', text(b.platform) ?? 'none'],
    ['see', list((b.see ?? []).map(quoted))]
], '    ');

const keyword = (k) => {
    const doc = { ...k };
    for (const [word, from, to] of CORRECTIONS) {
        if (word !== k.word) continue;
        const field = ['syntax', 'details'].find((f) => doc[f].includes(from));
        if (!field) throw new Error('nothing to correct any more in the text about ' + word);
        doc[field] = doc[field].replace(from, to);
    }
    return entry([
        ['syntax', quoted(doc.syntax)],
        ['summary', quoted(doc.summary)],
        ['details', text(doc.details) ?? 'none'],
        ['example', text(doc.example) ?? 'none']
    ], '    ');
};

const operator = (o) => entry([
    ['symbol', quoted(o.symbol)],
    ['name', quoted(o.name)],
    ['summary', quoted(o.summary)],
    ['example', text(o.example) ?? 'none']
], '    ');

const table = (name, pairs) => 'alloc ' + name + ' := freeze({\n' +
    pairs.map(([k, v]) => '    ' + quoted(k) + ': ' + v).join(',\n') + '\n})\n';

const out = `;;;omg

# tools/lsp/words.omg: what the language server says about builtins, keywords
# and operators.
#
# Made by make_words.mjs from vscode/server/src/builtins.ts and language.ts.
# Change it there, not here.

alloc SOURCES := freeze({
    "vscode/server/src/builtins.ts": "${sums[0]}",
    "vscode/server/src/language.ts": "${sums[1]}"
})

` + [
    table('BUILTINS', builtins.BUILTINS.map((b) => [b.name, callable(b)])),
    '# These raise an error. They are no builtins: a proc of that name is never called.\n' +
        table('RAISERS', builtins.RAISERS.map((b) => [b.name, callable(b)])),
    table('RESERVED', builtins.RESERVED_GLOBALS.map((g) => [g.name, entry([
        ['type', quoted(g.type)], ['summary', quoted(g.summary)], ['details', quoted(g.details)],
        ['example', text(g.example) ?? 'none']
    ], '    ')])),
    '# Raw mode: [signature, summary].\n' +
        table('RAW_OPS', builtins.RAW_OPS.map((r) => [r.name, list([quoted(r.signature), quoted(r.summary)])])),
    table('KEYWORDS', language.KEYWORD_DOCS.map((k) => [k.word, keyword(k)])),
    '# By the kind of their token.\n' +
        table('OPERATORS', Object.entries(language.OPERATOR_DOCS).map(([k, o]) => [k, operator(o)])),
    '# From the operators that bind least to those that bind most.\n' +
        'alloc PRECEDENCE := ' + list(language.PRECEDENCE.map(quoted)) + '\n',
    'alloc HEADER := ' + quoted(language.HEADER_DOC) + '\n',
    '# Words of other languages, and what is written here instead.\n' +
        table('FOREIGN', Object.entries(language.FOREIGN_WORDS).map(([k, v]) => [k, quoted(v)])),
    '# What people call a type who know it from elsewhere.\n' +
        table('OTHER_TYPES', Object.entries(language.TYPE_OTHER_NAMES).map(([k, v]) => [k, quoted(v)]))
].join('\n');

if (process.argv.includes('--check')) {
    const now = readFileSync(OUT, 'utf8').replace(/\r\n/g, '\n');
    if (now !== out) {
        console.error('tools/lsp/words.omg is out of date. Run: node tools/lsp/make_words.mjs');
        process.exit(1);
    }
} else {
    writeFileSync(OUT, out);
}
