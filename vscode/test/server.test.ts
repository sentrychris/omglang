// The language server of the extension in node, spoken to the way an editor does.
//
// What it answers is tested in OMG (tests/lsp of the repository, which has the same
// server as a program). Those tests run here once more, against this one.

import { test } from 'node:test';
import * as assert from 'node:assert/strict';
import { execFile, execFileSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';

import { Client, Published, uriOf } from './client';

const SERVER = path.resolve(__dirname, '..', 'server.js');
const REPO = path.resolve(__dirname, '..', '..', '..');
const OMG = process.env.OMG || path.join(REPO, 'bin', process.platform === 'win32' ? 'omg.exe' : 'omg');

test('the bundled server starts, checks a file and answers requests', async () => {
    assert.ok(fs.existsSync(SERVER), 'out/server.js is not built');
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-lsp-stdio-'));
    const client = new Client(SERVER);
    try {
        const init = await client.begin<{ capabilities: Record<string, unknown>; serverInfo: { name: string } }>(dir);
        assert.equal(init.serverInfo.name, 'omg-lsp');
        for (const cap of [
            'hoverProvider', 'completionProvider', 'signatureHelpProvider', 'definitionProvider', 'referencesProvider',
            'renameProvider', 'documentSymbolProvider', 'documentFormattingProvider', 'semanticTokensProvider',
            'codeActionProvider', 'foldingRangeProvider', 'documentHighlightProvider', 'workspaceSymbolProvider'
        ]) {
            assert.ok(init.capabilities[cap], cap);
        }

        const uri = uriOf(path.join(dir, 'a.omg'));
        const text = ';;;omg\nproc double(n) {\n    return n * 2\n}\nemit double(1, 2)\nemit length("abc")\n';
        client.notify('textDocument/didOpen', { textDocument: { uri, languageId: 'omg', version: 1, text } });
        const first = await client.until<Published>('textDocument/publishDiagnostics', (p) => p.uri === uri && p.diagnostics.length > 0);
        assert.equal(first.diagnostics.length, 1);
        assert.equal(first.diagnostics[0].code, 'arity');
        assert.equal(first.diagnostics[0].range.start.line, 4);

        const hover = await client.request<{ contents: { value: string } }>('textDocument/hover', {
            textDocument: { uri }, position: { line: 5, character: 7 }
        });
        assert.match(hover.contents.value, /length\(x\)/);

        const items = await client.request<{ label: string }[]>('textDocument/completion', {
            textDocument: { uri }, position: { line: 4, character: 7 }
        });
        assert.ok(items.some((i) => i.label === 'double'));

        const tokens = await client.request<{ data: number[] }>('textDocument/semanticTokens/full', { textDocument: { uri } });
        assert.ok(tokens.data.length >= 25 && tokens.data.length % 5 === 0);

        // Fixing the call clears the error; breaking the syntax brings the compiler's message.
        client.notify('textDocument/didChange', {
            textDocument: { uri, version: 2 },
            contentChanges: [{ range: { start: { line: 4, character: 13 }, end: { line: 4, character: 16 } }, text: '' }]
        });
        await client.until<Published>('textDocument/publishDiagnostics', (p) => p.uri === uri && p.diagnostics.length === 0);
        client.notify('textDocument/didChange', {
            textDocument: { uri, version: 3 },
            contentChanges: [{ range: { start: { line: 5, character: 0 }, end: { line: 5, character: 0 } }, text: 'emit (\n' }]
        });
        const broken = await client.until<Published>('textDocument/publishDiagnostics', (p) => p.uri === uri && p.diagnostics.length > 0);
        assert.match(broken.diagnostics[0].message, /^SyntaxError: /);

        // A request about a file the server has never seen must not hurt it.
        const nothing = await client.request('textDocument/hover', {
            textDocument: { uri: uriOf(path.join(dir, 'missing.omg')) }, position: { line: 0, character: 0 }
        });
        assert.equal(nothing, null);

        assert.equal(await client.end(), 0);
    } finally {
        client.proc.kill();
        fs.rmSync(dir, { recursive: true, force: true });
    }
});

test('without an omg it has the standard library with it, and with one that of the omg', async () => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-lsp-std-'));
    const [project, bin] = [path.join(dir, 'project'), path.join(dir, 'omg', 'bin')];
    fs.mkdirSync(project);
    fs.mkdirSync(path.join(bin, 'std'), { recursive: true });
    fs.writeFileSync(path.join(bin, 'std', 'only_here.omg'), ';;;omg\nproc hello() { return 1 }\n');
    const imported = async (args: string[], name: string): Promise<string[]> => {
        const client = new Client(SERVER, args);
        try {
            await client.begin(project);
            const uri = uriOf(path.join(project, 'a.omg'));
            const text = `;;;omg\nimport "${name}" as it\nemit length(it)\n`;
            client.notify('textDocument/didOpen', { textDocument: { uri, languageId: 'omg', version: 1, text } });
            const said = await client.until<Published>('textDocument/publishDiagnostics', (p) => p.uri === uri);
            return said.diagnostics.map((d) => d.code);
        } finally {
            client.proc.kill();
        }
    };
    try {
        assert.deepEqual(await imported([], 'std/list'), []);
        assert.equal((await imported([], 'std/only_here')).length, 1);
        assert.deepEqual(await imported(['--omg', path.join(bin, 'omg')], 'std/only_here'), []);
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
});

test('it passes the tests of tests/lsp', { concurrency: true }, async (t) => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'omg-lsp-suite-'));
    const program = path.join(dir, process.platform === 'win32' ? 'lsp_test.exe' : 'lsp_test');
    execFileSync(OMG, ['--build', 'tests/lsp/lsp_test.omg', program], { cwd: REPO, stdio: ['ignore', 'ignore', 'inherit'] });
    await Promise.all(['asked', 'keys', 'random'].map((part) => t.test(part, async () => {
        fs.mkdirSync(path.join(dir, part));
        const said = await new Promise<string>((resolve) => {
            execFile(program, [SERVER, path.join(dir, part), '--quick', '--only', part], { cwd: REPO }, (_err, stdout, stderr) => resolve(stdout + stderr));
        });
        assert.match(said, /^PASS \[lsp\]: \d+\/\d+ checks passed\s*$/);
    })));
    fs.rmSync(dir, { recursive: true, force: true });
});
