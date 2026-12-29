// The problem matchers of package.json, held to what `bin/omg` really says: a
// matcher that misses a new wording says nothing, and nobody notices.

import { test } from 'node:test';
import * as assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';

const VSCODE = path.resolve(__dirname, '..', '..');
const OMG = process.env.OMG || path.join(VSCODE, '..', 'bin', process.platform === 'win32' ? 'omg.exe' : 'omg');
const haveOmg = fs.existsSync(OMG) && process.platform !== 'darwin';

type Pattern = { regexp: string; file?: number; line?: number; column?: number; message?: number };
type Matcher = { name: string; pattern: Pattern | Pattern[] };
type Problem = { file: string; line: number; column: number; message: string };

const matchers: Matcher[] = JSON.parse(fs.readFileSync(path.join(VSCODE, 'package.json'), 'utf8')).contributes.problemMatchers;

/** As VS Code does it: a matcher of n patterns is tried on every n lines that follow each other. */
function problems(text: string, names: string[]): Problem[] {
    const lines = text.split(/\r?\n/);
    const out: Problem[] = [];
    for (const name of names) {
        const matcher = matchers.find((m) => m.name === name);
        assert.ok(matcher, name);
        const patterns = Array.isArray(matcher.pattern) ? matcher.pattern : [matcher.pattern];
        for (let at = 0; at + patterns.length <= lines.length; at++) {
            const found: Problem = { file: '', line: 0, column: 0, message: '' };
            const whole = patterns.every((p, i) => {
                const m = new RegExp(p.regexp).exec(lines[at + i]);
                if (!m) return false;
                if (p.file) found.file = path.basename(m[p.file]);
                if (p.line) found.line = Number(m[p.line]);
                if (p.column) found.column = Number(m[p.column] ?? 0);
                if (p.message) found.message = m[p.message];
                return true;
            });
            if (whole) out.push(found);
        }
    }
    return out;
}

function say(source: string, ...args: string[]): string {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-problems-'));
    try {
        fs.writeFileSync(path.join(dir, 'a.omg'), source);
        const r = spawnSync(OMG, args.length > 0 ? [...args, path.join(dir, 'a.omg')] : [path.join(dir, 'a.omg')], { encoding: 'utf8' });
        return r.stdout + r.stderr;
    } finally {
        fs.rmSync(dir, { recursive: true });
    }
}

const RUN = ['omg', 'omg-traceback'];

test('syntax errors, all of them, at their columns', { skip: !haveOmg }, () => {
    const found = problems(say(';;;omg\nalloc x := )\nemit 1\nemit [1, 2\nalloc := 3\n'), RUN);
    assert.ok(found.length >= 2, JSON.stringify(found));
    assert.deepEqual([found[0].file, found[0].line, found[0].column], ['a.omg', 2, 12]);
    assert.match(found[0].message, /^SyntaxError: /);
});

test('an error at run time is where it happened, not where it came through', { skip: !haveOmg }, () => {
    const text = say(';;;omg\nproc pick(xs, i) {\n    return 1 + xs[i]\n}\nemit "before"\nemit 2 * pick([1], 4)\n');
    assert.deepEqual(problems(text, RUN), [{ file: 'a.omg', line: 3, column: 18, message: 'IndexError: index 4 out of range for length 1' }]);
});

test('a kind without a text, and one with parts', { skip: !haveOmg }, () => {
    const found = problems(say(';;;omg\nraise("Shop.Closed", "till Monday")\n'), RUN);
    assert.deepEqual(found.map((p) => [p.line, p.column, p.message]), [[2, 1, 'Shop.Closed: till Monday']]);
});

test('a program that was built says only the places', () => {
    const text = 'Traceback (most recent call last):\n  File "a.omg", line 6, column 10, in <top-level>\n  File "a.omg", line 3, column 18, in pick\nIndexError: no\n';
    assert.deepEqual(problems(text, ['omg-traceback-built']), [{ file: 'a.omg', line: 3, column: 18, message: 'IndexError: no' }]);
});

test('what --check says', { skip: !haveOmg }, () => {
    const found = problems(say(';;;omg\nproc f() { return "a" - 1 }\nemit f\n', '--check'), ['omg-check']);
    assert.deepEqual(found.map((p) => [p.file, p.line, p.message.slice(0, 21)]), [['a.omg', 2, '`-` does not work for']]);
});
