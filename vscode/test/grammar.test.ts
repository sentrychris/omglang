// The TextMate grammar, run by the same engine VS Code uses.

import { before, test } from 'node:test';
import * as assert from 'node:assert/strict';

import * as textmate from 'vscode-textmate';

import * as colours from './colours';

let grammar: textmate.IGrammar;
let markdown: textmate.IGrammar;

before(async () => { ({ grammar, markdown } = await colours.grammars()); });

const tokenize = (source: string, g: textmate.IGrammar = grammar): colours.Tok[] => colours.tokenize(source, g);

/** The scopes of the nth token whose text is exactly `text`. */
function scopeOf(source: string, text: string, nth = 1): string {
    const hits = tokenize(source).filter((t) => t.text === text);
    assert.ok(hits.length >= nth, 'no token ' + JSON.stringify(text) + ' in ' + JSON.stringify(source));
    return hits[nth - 1].scopes;
}

function has(source: string, text: string, scope: string, nth = 1): void {
    const got = scopeOf(source, text, nth);
    assert.ok(got.split(' ').some((s) => s === scope || s.startsWith(scope + '.')), JSON.stringify(text) + ' is ' + (got || 'unscoped') + ', expected ' + scope);
}

function hasNot(source: string, text: string, scope: string, nth = 1): void {
    const got = scopeOf(source, text, nth);
    assert.ok(!got.split(' ').some((s) => s === scope || s.startsWith(scope + '.')), JSON.stringify(text) + ' should not be ' + scope + ' (is ' + got + ')');
}

test('header, comments and doc tags', () => {
    has(';;;omg', 'omg', 'keyword.control.directive');
    has('# plain', ' plain', 'comment.line.number-sign');
    has('emit 1 # after code', ' after code', 'comment.line');
    has('/* one\n   two */', '   two ', 'comment.block');
    has('/** doc */', ' doc ', 'comment.block.documentation');
    has('# @param name the thing', '@param', 'keyword.other.documentation.tag');
    has('# @param name the thing', 'name', 'variable.parameter.documentation');
    has('# TODO later', 'TODO', 'keyword.other.todo');
    hasNot('# if x and proc', ' if x and proc', 'keyword');
});

test('default values of parameters', () => {
    const line = 'proc f(a, b := g(x, "s)"), c: Int := [1, 2], d := proc(y) { return y }) { return z }';
    for (const name of ['a', 'b', 'c', 'd', 'y']) has(line, name, 'variable.parameter');
    has(line, ':=', 'keyword.operator.assignment');
    has(line, 'g', 'entity.name.function');
    has(line, 'x', 'variable.other.readwrite');
    has(line, 's)', 'string.quoted.double');
    has(line, 'Int', 'support.type');
    has(line, '2', 'constant.numeric');
    has(line, 'return', 'keyword.control', 2);
    has(line, 'z', 'variable.other.readwrite');
    for (const t of tokenize(line)) assert.ok(!t.scopes.includes('invalid'), t.text);
});

test('strings and escapes', () => {
    has('emit "hi"', 'hi', 'string.quoted.double');
    for (const esc of ['\\n', '\\t', '\\r', '\\\\', '\\"', '\\0', "\\'", '\\x41', '\\xff', '\\u00e9', '\\u{1F600}', '\\u{41}']) {
        has('emit "a' + esc + 'b"', esc, 'constant.character.escape');
    }
    hasNot('emit "a\\qb"', '\\q', 'constant.character.escape');
    hasNot('emit "a\\qb"', '\\q', 'invalid');
    has('emit "a \\" still"', ' still', 'string');
    has('alloc s := "first\nsecond"', 'second', 'string', 1);
    hasNot('emit "if # not a comment"', 'if # not a comment', 'comment');
    has('emit "x" + y', 'y', 'variable.other.readwrite');
});

test('f-strings and interpolations', () => {
    has('emit f"hi {name}!"', 'f', 'storage.type.string');
    has('emit f"hi {name}!"', 'hi ', 'string.interpolated');
    has('emit f"hi {name}!"', '{', 'punctuation.section.interpolation.begin');
    has('emit f"hi {name}!"', 'name', 'variable.other.readwrite');
    has('emit f"hi {name}!"', '}', 'punctuation.section.interpolation.end');
    has('emit f"hi {name}!"', '!', 'string.interpolated');
    hasNot('emit f"hi {name}!"', '!', 'invalid');
    has('emit f"{{lit}}"', '{{', 'constant.character.escape');
    has('emit f"{{lit}}"', '}}', 'constant.character.escape');
    has('emit f"\\x41 {0xff}"', '\\x41', 'constant.character.escape');
    has('emit f"\\x41 {0xff}"', '0xff', 'constant.numeric.hex');
    has('emit f"{ {a: 1}.a }"', 'a', 'variable.other.property');
    has('emit f"bad }"', '}', 'invalid.illegal');
    // Multi-level nested braces inside f-strings must never be marked invalid.
    for (const nested of [
        'emit f"{ {a: {b: 1}}.a.b }"',
        'emit f"{ (proc() { if true { return 1 } return 0 })() }"',
        'emit f"{ [{a: {b: 1}}][0].a.b }"'
    ]) {
        const bad = tokenize(nested).filter((t) => t.scopes.includes('invalid.'));
        assert.deepEqual(bad, [], nested);
    }
    // Word ending in `f` before a quote is not an f-string.
    has('if"hi"', 'if', 'keyword.control.conditional');
    has('if"hi"', 'hi', 'string.quoted.double');
});

test('formats in f-strings', () => {
    for (const [value, format] of [['x', ':.2f'], ['x', ':*^10'], ['x', ':08b'], ['x', ':+,.1'], ['f(1)', ':>4']]) {
        const toks = tokenize('emit f"{' + value + format + '}"');
        assert.ok(toks.some((t) => t.text === format && t.scopes.includes('constant.other.placeholder')), value + format);
        assert.ok(!toks.some((t) => t.scopes.includes('invalid')), value + format);
    }
    const toks = tokenize('emit f"{a ? b : c}"');
    assert.ok(!toks.some((t) => t.scopes.includes('placeholder')), 'the colon of a ternary');
});

test('numbers', () => {
    has('emit 42', '42', 'constant.numeric.integer');
    has('emit 1_000_000', '1_000_000', 'constant.numeric.integer');
    has('emit 3.14', '3.14', 'constant.numeric.float');
    has('emit 1_000.25_5e-1_0', '1_000.25_5e-1_0', 'constant.numeric.float');
    has('emit 1.5e-3', '1.5e-3', 'constant.numeric.float');
    has('emit 2e9', '2e9', 'constant.numeric.float');
    has('emit 0b1010', '0b1010', 'constant.numeric.binary');
    has('emit 0b1010_0101', '0b1010_0101', 'constant.numeric.binary');
    has('emit 0xff', '0xff', 'constant.numeric.hex');
    has('emit 0XDEAD_BEEF', '0XDEAD_BEEF', 'constant.numeric.hex');
    has('emit 0o755', '0o755', 'constant.numeric.octal');
    has('emit 0O7_5_5', '0O7_5_5', 'constant.numeric.octal');
    has('emit 0b102', '0b102', 'invalid.illegal');
    has('emit 0xG', '0xG', 'invalid.illegal');
    has('emit 0x_ff', '0x_ff', 'invalid.illegal');
    has('emit 0o8', '0o8', 'invalid.illegal');
    has('emit 1__0', '1__0', 'invalid.illegal');
    has('emit 100_', '100_', 'invalid.illegal');
    has('emit xs[1].y', '1', 'constant.numeric.integer');
    has('emit x1', 'x1', 'variable.other.readwrite');
});

test('keywords', () => {
    for (const k of ['if', 'elif', 'else', 'loop', 'for', 'in', 'break', 'continue', 'return', 'try', 'except']) {
        has(k + ' x', k, 'keyword.control');
    }
    has('alloc x := 1', 'alloc', 'storage.type');
    has('proc f() {', 'proc', 'storage.type.function');
    has('emit x', 'emit', 'keyword.other');
    has('facts x', 'facts', 'keyword.other');
    for (const k of ['and', 'or', 'not']) has('emit a ' + k + ' b', k, 'keyword.operator.expression');
    has('emit true', 'true', 'constant.language.boolean');
    has('emit false', 'false', 'constant.language.boolean');
    has('emit none', 'none', 'constant.language');
    hasNot('alloc format := 1', 'format', 'keyword');
    hasNot('alloc info := 1', 'info', 'keyword');
    hasNot('emit loops', 'loops', 'keyword');
});

test('declarations', () => {
    const src = 'proc greet(name, times) {';
    has(src, 'greet', 'entity.name.function');
    has(src, 'name', 'variable.parameter');
    has(src, 'times', 'variable.parameter');
    const anon = 'alloc f := proc(a, b) { return a + b }';
    has(anon, 'proc', 'storage.type.function');
    has(anon, 'a', 'variable.parameter');
    has(anon, 'b', 'variable.parameter');
    has('alloc fs := [proc(x) { return x }]', 'x', 'variable.parameter');
    has('import "./lib/util.omg" as util', 'util', 'entity.name.namespace');
    has('import "./lib/util.omg" as util', './lib/util.omg', 'string.quoted.double');
    has('import "./lib/util.omg" as util', 'as', 'keyword.control.import');
    has('alloc MAX_SIZE := 1', 'MAX_SIZE', 'variable.other.constant');
    has('alloc count := 1', 'count', 'variable.other.readwrite');
    has('emit MAX_SIZE', 'MAX_SIZE', 'variable.other.constant');
});

test('types', () => {
    const src = 'proc take(xs: [Int]?, by: {zoo.Dog | None}, last): Dog? { return none }';
    has(src, 'xs', 'variable.parameter');
    has(src, 'Int', 'support.type');
    has(src, 'Dog', 'entity.name.type');
    has(src, 'None', 'support.type');
    has(src, 'last', 'variable.parameter');
    has(src, 'Dog', 'entity.name.type', 2);
    has(src, 'return', 'keyword.control');
    has('alloc n: Int := 3', 'n', 'variable.other.readwrite');
    has('alloc n: Int := 3', 'Int', 'support.type');
    has('alloc MOST: Int | Float := 3', 'Float', 'support.type');
    has('alloc f := proc(a: String): {Int} { return {a: 1} }', 'Int', 'support.type');
    hasNot('emit ok ? f(x) : Int', 'Int', 'support.type');
});

test('types of procs, in brackets, and names for types', () => {
    const src = 'proc first(xs: [Int], fits: proc(at: Int, String): (Bool | None), n: Int := 3): (proc(): Dog)? { return none }';
    for (const name of ['xs', 'fits', 'at', 'n']) has(src, name, 'variable.parameter');
    has(src, 'proc', 'storage.type.function', 2);
    has(src, 'String', 'support.type');
    has(src, 'Bool', 'support.type');
    has(src, 'None', 'support.type');
    has(src, 'proc', 'storage.type.function', 3);
    has(src, 'Dog', 'entity.name.type');
    has(src, 'return', 'keyword.control');
    has('proc f(): {Int} { return {a: 1} }', 'a', 'meta.object-literal.key');
    has('alloc f: (proc(): zoo.Dog)? := none', 'Dog', 'entity.name.type');
    has('alloc f: (proc(): zoo.Dog)? := none', 'none', 'constant.language');

    const names = 'type Json := None | [Json] |   # so far\n    {Json} | (\n    proc(at: Int): Pet\n)?\nJson := Pet';
    has(names, 'type', 'storage.type');
    has(names, 'Json', 'entity.name.type');
    has(names, 'None', 'support.type');
    has(names, 'Json', 'entity.name.type', 2);
    has(names, ' so far', 'comment.line');
    has(names, 'Json', 'entity.name.type', 3);
    has(names, 'at', 'variable.parameter');
    has(names, 'Pet', 'entity.name.type');
    has(names, 'Json', 'variable.other.readwrite', 4);
    has(names, 'Pet', 'variable.other.readwrite', 2);
    has('type A :=\nalloc b := 1', 'alloc', 'storage.type.variable');
});

test('types in patterns, loops and comprehensions', () => {
    const pattern = 'alloc [a: Int, [b: Pet?, _]] := [Int, 2]';
    has(pattern, 'alloc', 'storage.type.variable');
    has(pattern, 'a', 'variable.other.readwrite');
    has(pattern, 'Int', 'support.type');
    has(pattern, 'Pet', 'entity.name.type');
    has(pattern, ':=', 'keyword.operator.assignment');
    hasNot(pattern, 'Int', 'support.type', 2);
    const fields = 'alloc {name, age as years: Int, address as {city: String}} := f({city: Int})';
    has(fields, 'alloc', 'storage.type.variable');
    has(fields, 'name', 'variable.other.readwrite');
    has(fields, 'as', 'keyword.control.import');
    has(fields, 'years', 'variable.other.readwrite');
    has(fields, 'Int', 'support.type');
    has(fields, 'String', 'support.type');
    has(fields, 'city', 'meta.object-literal.key', 2);
    has('alloc {name: String,\n    age: Int} := p', 'Int', 'support.type');
    has('alloc [first, *rest] := xs', '*', 'keyword.operator');
    has('for {name, age: Int} in people { emit age }', 'Int', 'support.type');
    const arm = 'case alloc {kind: "circle", open: true, radius: Float, state: Color.RED} if radius > limit { emit {radius: Int} }';
    has(arm, 'case', 'keyword.control.conditional');
    has(arm, 'alloc', 'storage.type.variable');
    has(arm, 'circle', 'string.quoted');
    has(arm, 'true', 'constant.language.boolean');
    has(arm, 'Float', 'support.type');
    has(arm, 'if', 'keyword.control.conditional');
    has(arm, 'limit', 'variable.other.readwrite');
    has(arm, 'emit', 'keyword.other.emit');
    has(arm, 'radius', 'meta.object-literal.key', 3);
    has('case alloc size: Int { emit size }', 'Int', 'support.type');
    has('case alloc size: Int if size > 1 { emit size }', 'Int', 'support.type');
    for (const src of ['for k: String, v: Int in f(Int) { emit k }', 'emit {k: v for k: String, v: Int in f(Int)}']) {
        has(src, 'for', 'keyword.control.loop');
        has(src, 'String', 'support.type');
        has(src, 'Int', 'support.type');
        has(src, 'in', 'keyword.control.loop');
        has(src, 'f', 'entity.name.function.call');
        hasNot(src, 'Int', 'support.type', 2);
    }
    has('emit [x for [x: Int, y] in xs if y]', 'Int', 'support.type');
    has('emit [x for x: Int in xs]', 'xs', 'variable.other.readwrite');
});

test('keys of dicts that are worked out', () => {
    has('emit {[name]: 1}', 'name', 'variable.other.readwrite');
    has('emit {[f(name)]: 1, plain: 2}', 'plain', 'meta.object-literal.key');
    has('emit {["a" + b]: c}', 'b', 'variable.other.readwrite');
});

test('words that are names everywhere else', () => {
    for (const word of ['type', 'defer', 'yield']) {
        for (const src of ['alloc W := 5', 'W := W + 1', 'if W { f() }', 'emit W', 'emit a.W', 'emit f(W, 1)', 'emit [W]', 'if W in xs { f() }', 'if not W and a { f() }', 'if W is none { f() }', 'for W in xs { f() }']) {
            hasNot(src.replace(/W/g, word), word, 'storage.type');
            hasNot(src.replace(/W/g, word), word, 'keyword');
        }
        has('emit {W: 1}'.replace('W', word), word, 'meta.object-literal.key');
    }
    for (const src of ['defer file_close(f)', 'defer { f() }', 'defer emit 1', 'proc f() { defer g() }', 'if a { defer self.close() }']) {
        has(src, 'defer', 'keyword.control');
    }
    for (const src of ['proc f() { yield x }', 'yield [1, 2]', 'yield "a"', 'yield -n', 'if a { yield {b: 1} }', 'yield not a']) {
        has(src, 'yield', 'keyword.control');
    }
    has('emit g is Generator', 'Generator', 'variable.language');
});

test('kinds of errors', () => {
    const src = 'try { f() } except err: KeyError | Lost | FileError.NotFound { emit {a: err} } except { raise() }';
    has(src, 'FileError.NotFound', 'entity.name.type');
    has(src, 'except', 'keyword.control.exception');
    has(src, 'err', 'variable.other.readwrite');
    has(src, 'KeyError', 'entity.name.type');
    has(src, 'Lost', 'entity.name.type');
    has(src, 'emit', 'keyword.other.emit');
    has(src, 'raise', 'keyword.control.exception');
});

test('calls, builtins and members', () => {
    has('emit length(xs)', 'length', 'support.function.builtin');
    has('emit tcp_nonblocking(h, true)', 'tcp_nonblocking', 'support.function.builtin');
    has('emit stdin_read_bytes()', 'stdin_read_bytes', 'support.function.builtin');
    has('emit helper(xs)', 'helper', 'entity.name.function');
    hasNot('emit helper(xs)', 'helper', 'support.function');
    // A builtin's name is only the builtin when it is called on its own.
    hasNot('alloc length := 3', 'length', 'support.function');
    hasNot('emit obj.length(1)', 'length', 'support.function');
    has('emit obj.length(1)', 'length', 'entity.name.function.member');
    hasNot('emit lengthen(1)', 'lengthen', 'support.function');
    has('panic("no")', 'panic', 'keyword.control.exception');
    has('raise("no")', 'raise', 'keyword.control.exception');
    has('emit __peek64(p)', '__peek64', 'support.function.intrinsic');
    has('emit args[1]', 'args', 'variable.language');
    hasNot('emit cfg.args', 'args', 'variable.language');
    // A dotted name is a property, not a module: `ed` here is a dict.
    hasNot('emit ed.cols', 'ed', 'entity.name.namespace');
    has('emit ed.cols', 'cols', 'variable.other.property');
    has('ed.buf.insert(0, x)', 'buf', 'variable.other.property');
    has('ed.buf.insert(0, x)', 'insert', 'entity.name.function.member');
    hasNot('if (x) {', 'if', 'entity.name.function');
});

test('dict keys and slices', () => {
    has('alloc d := {name: 1}', 'name', 'variable.other.property');
    has('alloc d := {\n    name: 1,\n    size: 2\n}', 'size', 'meta.object-literal.key');
    // The part before the colon of a slice is a value.
    hasNot('emit xs[a:b]', 'a', 'meta.object-literal.key');
    has('emit xs[a:b]', ':', 'punctuation.separator.slice');
    hasNot('emit s[start:start + n]', 'start', 'meta.object-literal.key');
    // A dict inside a list has keys again; a slice inside that dict does not.
    has('alloc rows := [{id: xs[i:j]}]', 'id', 'meta.object-literal.key');
    hasNot('alloc rows := [{id: xs[i:j]}]', 'i', 'meta.object-literal.key');
    has('x := y', ':=', 'keyword.operator.assignment');
    hasNot('x := y', 'x', 'meta.object-literal.key');
    hasNot('xs[i] := y', 'i', 'meta.object-literal.key');
});

test('operators', () => {
    has('emit 7 // 2', '//', 'keyword.operator.arithmetic');
    hasNot('emit 7 // 2', '//', 'comment');
    has('emit 7 // 2', '2', 'constant.numeric');
    for (const op of ['+', '-', '*', '/', '%']) has('emit a ' + op + ' b', op, 'keyword.operator.arithmetic');
    for (const op of ['==', '!=', '<', '>', '<=', '>=']) has('emit a ' + op + ' b', op, 'keyword.operator.comparison');
    for (const op of ['&', '|', '^', '<<', '>>']) has('emit a ' + op + ' b', op, 'keyword.operator.bitwise');
    has('emit ~a', '~', 'keyword.operator.bitwise');
    for (const op of [':=', '+=', '-=', '*=', '/=', '//=', '%=', '&=', '|=', '^=', '<<=', '>>=']) {
        has('x ' + op + ' 1', op, 'keyword.operator.assignment');
        hasNot('x ' + op + ' 1', op, 'invalid.illegal');
    }
});

test('what OMG does not have is marked', () => {
    has('x = 1', '=', 'invalid.illegal');
    has("emit 'single'", "'single'", 'invalid.illegal');
    has('emit a && b', '&&', 'invalid.illegal');
    has('emit a || b', '||', 'invalid.illegal');
    has('emit !a', '!', 'invalid.illegal');
    has('emit 1;', ';', 'invalid.illegal');
});

test('OMG inside a Markdown code fence', () => {
    const doc = 'Some text with emit in it.\n\n```omg\nemit length("abc")\n```\n\nafter\n';
    const toks = tokenize(doc, markdown);
    const find = (text: string, nth = 1): string => toks.filter((t) => t.text === text)[nth - 1]?.scopes ?? '(none)';
    assert.match(find('length'), /meta\.embedded\.block\.omg.*support\.function\.builtin\.omg/);
    assert.match(find('emit'), /keyword\.other\.emit\.omg/);
    assert.doesNotMatch(find('Some text with emit in it.'), /omg/);
    assert.doesNotMatch(find('after'), /omg/);
});

test('wave 5: match, case, ranges, ternary, comprehensions, destructuring and new builtins', () => {
    // match / case keywords
    has('match x {', 'match', 'keyword.control.conditional');
    has('case 1, 2 {', 'case', 'keyword.control.conditional');
    hasNot('alloc match_count := 1', 'match_count', 'keyword');
    hasNot('alloc case_id := 1', 'case_id', 'keyword');

    // ranges (.. and ..=) vs floats
    has('emit 1..5', '1', 'constant.numeric.integer');
    has('emit 1..5', '..', 'keyword.operator.range');
    has('emit 1..5', '5', 'constant.numeric.integer');
    has('emit 1..=5', '..=', 'keyword.operator.range');
    hasNot('emit 1..=5', '..=', 'invalid');
    has('emit 0..n', 'n', 'variable.other.readwrite');
    hasNot('emit 0..n', 'n', 'variable.other.property');
    has('emit 1.5', '1.5', 'constant.numeric.float');

    // ternary (? :) without false dict-key or illegal scopes
    has('emit cond ? a : b', '?', 'keyword.operator.ternary');
    has('emit cond ? a : b', ':', 'keyword.operator.ternary');
    hasNot('emit cond ? a : b', '?', 'invalid');
    has('emit cond ? a : b', 'a', 'variable.other.readwrite');
    hasNot('emit cond ? a : b', 'a', 'meta.object-literal.key');
    has('emit cond ? true : false', 'true', 'constant.language.boolean');
    hasNot('emit cond ? true : false', 'true', 'meta.object-literal.key');
    has('emit c ? {k: 1} : {m: 2}', 'k', 'meta.object-literal.key');
    has('emit xs[c ? 0 : 1 : 4]', ':', 'keyword.operator.ternary', 1);
    has('emit xs[c ? 0 : 1 : 4]', ':', 'punctuation.separator.slice', 2);

    // list comprehensions, membership, destructuring, bare return — zero invalid scopes
    for (const line of [
        'alloc ys := [x * 2 for x in 0..=5 if x not in [1, 3]]',
        'alloc [a, [b, _]] := [1, [2, 3]]',
        '[a, b] := [b, a]',
        'emit a ? b ? 1 : 2 : 3',
        'emit f"{cond ? 1 : 2}"'
    ]) {
        const bad = tokenize(line).filter((t) => t.scopes.includes('invalid.'));
        assert.deepEqual(bad, [], line);
    }

    // 3 new OS builtins
    has('emit env_get("HOME")', 'env_get', 'support.function.builtin');
    has('file_remove("tmp.txt")', 'file_remove', 'support.function.builtin');
    has('file_rename("a", "b")', 'file_rename', 'support.function.builtin');
    hasNot('emit obj.env_get("x")', 'env_get', 'support.function');
    hasNot('alloc file_remove := 1', 'file_remove', 'support.function');
});

test('wave 6 and OOP: ??, |>, **, finally, class, extends, super, self, static, is', () => {
    // New operators: ??, |>, **
    has('emit a ?? b', '??', 'keyword.operator.coalesce');
    hasNot('emit a ?? b', '??', 'keyword.operator.ternary');
    has('emit a ?? b ? c : d', '??', 'keyword.operator.coalesce');
    has('emit a ?? b ? c : d', '?', 'keyword.operator.ternary');
    has('emit a ?? b ? c : d', ':', 'keyword.operator.ternary');
    has('emit x |> f |> g(1)', '|>', 'keyword.operator.pipe');
    hasNot('emit x |> f', '|>', 'invalid');
    has('emit 2 ** 10', '**', 'keyword.operator.arithmetic');
    hasNot('emit 2 ** 10', '**', 'invalid');
    has('alloc d := {**a, k: 1, **b}', '**', 'keyword.operator.arithmetic');
    has('alloc xs := [*a, 3, *b]', '*', 'keyword.operator.arithmetic');
    has('emit xs[::2]', ':', 'punctuation.separator.slice', 1);
    has('emit xs[::2]', ':', 'punctuation.separator.slice', 2);
    has('emit xs[::-1]', ':', 'punctuation.separator.slice', 2);

    // finally keyword
    has('try { emit 1 } finally { emit 2 }', 'finally', 'keyword.control.exception');
    hasNot('alloc finally_ok := 1', 'finally_ok', 'keyword');

    // OOP class declaration & keywords
    has('class Dog extends Animal {', 'class', 'storage.type.class');
    has('class Dog extends Animal {', 'Dog', 'entity.name.class');
    has('class Dog extends Animal {', 'extends', 'storage.modifier');
    has('class Dog extends Animal {', 'Animal', 'entity.other.inherited-class');
    has('class Cat extends get_base() {', 'Cat', 'entity.name.class');
    has('class Cat extends get_base() {', 'get_base', 'entity.name.function.call');
    has('static alloc count := 0', 'static', 'storage.modifier');
    has('static proc total() {', 'static', 'storage.modifier');
    has('static proc total() {', 'total', 'entity.name.function');
    has('self.name := name', 'self', 'variable.language.self');
    has('self.name := name', 'name', 'variable.other.property', 1);
    has('super.init(name)', 'super', 'variable.language.super');
    has('super.init(name)', 'init', 'entity.name.function.member');
    has('emit rex is Dog', 'is', 'keyword.operator.expression');
    has('emit rex is not Cat', 'is', 'keyword.operator.expression');
    has('emit rex is not Cat', 'not', 'keyword.operator.expression');
    hasNot('alloc island := 1', 'island', 'keyword');
    hasNot('alloc selfish := 1', 'selfish', 'keyword');
    hasNot('alloc superman := 1', 'superman', 'keyword');
    hasNot('alloc classify := 1', 'classify', 'keyword');

    // Zero invalid scopes across complex Wave 6 & OOP constructs
    for (const line of [
        'alloc m := {f"k{i}": i ** 2 for i in 0..5 if i % 2 == 0}',
        'alloc r := [a + b for i, [a, b] in pairs]',
        'alloc x := a ?? b ?? (c ? 1 : 2)',
        'alloc y := {**d1, k: v, **d2} |> fmt',
        'emit f"{self.name}: {super.speak()} -> {self.radius ** 2}"',
        'class Sub extends mod.Base { static alloc N := 1 }'
    ]) {
        const bad = tokenize(line).filter((t) => t.scopes.includes('invalid.'));
        assert.deepEqual(bad, [], line);
    }
});
