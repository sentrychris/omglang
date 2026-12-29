// The language server for the extension: tools/lsp of this repository, compiled to
// JavaScript with the repository's own `omg`, and the standard library that it needs
// where there is no `omg`.
//
//   out/omg-lsp.js   a function that gives the procs of the program (server/src/host.ts)
//   out/std/         a copy of std/
//
// Needs bin/omg (bin/omg.exe on Windows), or the one that the variable OMG names: on
// macOS and ARM scripts/build.sh makes one.

import { transform } from 'esbuild';
import { execFileSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const SOURCE = 'tools/lsp/embedded.omg';

export async function buildServer(root, production) {
    const repository = join(root, '..');
    const omg = process.env.OMG || join(repository, 'bin', process.platform === 'win32' ? 'omg.exe' : 'omg');
    if (!existsSync(omg)) throw new Error(`There is no ${omg}: see scripts/build.sh, or name an omg in the variable OMG.`);
    const out = join(root, 'out');
    const work = mkdtempSync(join(tmpdir(), 'omg-lsp-'));
    try {
        const file = join(work, 'server.js');
        // From the root of the repository, so that the paths in its errors are short ones.
        execFileSync(omg, ['--emit-js', SOURCE, file], { cwd: repository, stdio: ['ignore', 'ignore', 'inherit'] });
        // The program becomes the inside of a function, which chooses what `process` is.
        const text = 'module.exports = (process, require) => {\n' + readFileSync(file, 'utf8') +
            '\nreturn { procs: omg_func_table, bytes: omg_bytes_from, proc: (name, count, fn) => new OmgProc(fn, null, name, count, 0) };\n};\n';
        const { code } = await transform(text, { minify: production, target: 'node18', loader: 'js', legalComments: 'none' });
        mkdirSync(out, { recursive: true });
        writeFileSync(join(out, 'omg-lsp.js'), code);
    } finally {
        rmSync(work, { recursive: true, force: true });
    }
    rmSync(join(out, 'std'), { recursive: true, force: true });
    cpSync(join(repository, 'std'), join(out, 'std'), { recursive: true, filter: (name) => !/\.[a-z]+$/.test(name) || name.endsWith('.omg') });
}
