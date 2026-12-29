// The grammar on every program of the repository. They all work, so nothing in them may be
// marked as invalid. There are thousands, so a few threads share them.

import { test } from 'node:test';
import * as assert from 'node:assert/strict';
import * as fs from 'node:fs';
import { availableParallelism } from 'node:os';
import * as path from 'node:path';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';

import { REPO, grammars, tokenize } from './colours';

function programs(): string[] {
    const files: string[] = [];
    const walk = (dir: string): void => {
        for (const d of fs.readdirSync(dir, { withFileTypes: true })) {
            if (d.name === 'node_modules' || d.name === '.git' || d.name === 'target') continue;
            const p = path.join(dir, d.name);
            if (d.isDirectory()) walk(p);
            else if (d.name.endsWith('.omg')) files.push(path.relative(REPO, p).split(path.sep).join('/'));
        }
    };
    walk(REPO);
    // These are meant to be wrong, and vscode/out has a copy of std/.
    return files.filter((f) => !f.includes('conformance/fail/') && !f.startsWith('tests/syntax/') && !f.startsWith('vscode/out/'));
}

async function look(files: string[]): Promise<string[]> {
    const { grammar } = await grammars();
    const bad: string[] = [];
    for (const f of files) {
        for (const t of tokenize(fs.readFileSync(path.join(REPO, f), 'utf8'), grammar)) {
            if (t.scopes.includes('invalid.')) bad.push(f + ':' + t.line + ' ' + JSON.stringify(t.text));
        }
    }
    return bad;
}

if (isMainThread) {
    test('nothing in the repository is marked invalid', async () => {
        // The large ones first, so that every thread has as much to do as the others.
        const size = (f: string) => fs.statSync(path.join(REPO, f)).size;
        const files = programs().map((f) => ({ f, n: size(f) })).sort((a, b) => b.n - a.n).map((x) => x.f);
        assert.ok(files.length > 100);
        const threads = Math.max(1, availableParallelism());
        const found = await Promise.all(Array.from({ length: threads }, (_, i) => new Promise<string[]>((resolve, reject) => {
            const worker = new Worker(__filename, { workerData: files.filter((_f, n) => n % threads === i) });
            worker.on('message', resolve);
            worker.on('error', reject);
            worker.on('exit', () => reject(new Error('a thread ended without an answer')));
        })));
        assert.deepEqual(found.flat().slice(0, 20), []);
    });
} else {
    void look(workerData as string[]).then((bad) => parentPort?.postMessage(bad));
}
