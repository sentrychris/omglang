// Uses the packaged extension in a real VS Code, as a person would: by keys, and by
// looking at what is on the screen. Not part of `npm test`, because it downloads VS Code.
//
//   npm run package
//   npm run try                      on Linux x86-64, needs Playwright, and Xvfb without a screen
//       -- --code PATH/bin/code      a VS Code that is there already
//       -- --only debug,errors       some of the parts
//       -- --pictures DIR            what the screen looked like after each part
//
// It tries the newest VS Code. OMG names another omg than bin/omg.

import { execFileSync, spawn } from 'node:child_process';
import * as assert from 'node:assert/strict';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';

import { Window, install } from './window.mjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const omg = process.env.OMG || join(root, '..', 'bin', 'omg');
const option = (name, other) => (process.argv.includes(name) ? process.argv[process.argv.indexOf(name) + 1] : other);
const pictures = option('--pictures', '');
const only = option('--only', '').split(',').filter(Boolean);

const SHOP = `;;;omg
import "stock.omg" as stock

# What everything in the basket costs.
# @param basket how many of each thing
proc total(basket) {
    alloc sum := 0
    for name in dict_keys(basket) {
        alloc price := stock.price_of(name)
        sum += price * basket[name]
    }
    return sum
}

alloc basket := {apple: 3, pear: 2}
emit f"together {total(basket)}"
emit args[1:]
`;
const STOCK = `;;;omg
alloc PRICES := {apple: 5, pear: 7}

# The price of one.
proc price_of(name) {
    return PRICES[name]
}
`;
const SLIPS = `;;;omg
proc double(n) {
return n * 2
}
emit double(1, 2)
`;
const ERRORS = `;;;omg
alloc prices := [3, 4]
proc nth(i) {
    return prices[i]
}
emit nth(1)
emit nth(2)
`;
const FILES = {
    'shop.omg': SHOP, 'stock.omg': STOCK, 'slips.omg': SLIPS, 'errors.omg': ERRORS,
    'library.omg': ';;;omg\nimport "std/list" as list\nemit list.reverse([2, 1])\n',
    'old.omg': ';;;omg\nimport "std/list" as list\nemit list.min_val([2, 1])\n'
};

// ---- The parts ----------------------------------------------------------------
//
// Four windows, beside each other, each with a VS Code and a folder of its own. What is
// in one of them goes on where the part before it stopped.

const writing = {
    async 'problems, repaired by typing'(w, at) {
        await w.go('slips.omg', 5, 13);
        await w.command('View: Focus Problems');
        await w.see('.markers-panel .monaco-list-row', /function 'double' expects 1 argument, got 2.*\[Ln 5, Col 6\]/);
        await w.go('slips.omg', 5, 14);
        await w.key('Delete', 'Delete', 'Delete');
        await w.wait('no more problems', async () => (await w.read('.markers-panel')).some((t) => /No problems have been detected/.test(t)));
        await w.command('View: Toggle Panel Visibility');
        assert.equal(await w.saved(at('slips.omg')), SLIPS.replace(', 2', ''));
    },
    async format(w, at) {
        await w.go('slips.omg');
        await w.command('Format Document');
        await w.wait('the text in order', async () => (await w.read('.view-lines'))[0].includes(' return n * 2'));
        assert.equal(await w.saved(at('slips.omg')), SLIPS.replace(', 2', '').replace('return n', '    return n'));
    },
    async 'what will go away'(w, at) {
        await w.go('old.omg', 3, 12);
        await w.see('.view-lines .squiggly-inline-deprecated', /^min_val$/);
        await w.key('Control+.');
        await w.see('.action-widget .monaco-list-row', /^Change to 'min'$/);
        await w.key('Enter');
        await w.wait('the other name', async () => (await w.read('.view-lines'))[0].includes('list.min([2, 1])'));
        assert.equal(await w.saved(at('old.omg')), FILES['old.omg'].replace('min_val', 'min'));
    },
    async hover(w) {
        await w.go('shop.omg', 9, 32);
        await w.hover(/proc price_of\(name\).*The price of one\./);
        await w.go('shop.omg', 8, 20);
        await w.hover(/dict_keys\(d\).*builtin/);
    },
    async 'completion and parameters'(w, at) {
        await w.go('shop.omg', 17, 14);
        await w.key('Enter');
        await w.type('emit stock.pr');
        await w.see('.suggest-widget .monaco-list-row', /^price_of/);
        await w.key('Tab');
        await w.type('(');
        await w.see('.parameter-hints-widget', /price_of\(name\)/);
        await w.key('Escape');
        await w.type('"pear"');
        assert.match(await w.saved(at('shop.omg')), /\nemit args\[1:\]\nemit stock\.price_of\("pear"\)\n$/);
        for (let i = 0; i < 40 && (await w.read('.view-lines'))[0].includes('pear")'); i++) await w.key('Control+Z');
        writeFileSync(at('shop.omg'), SHOP);
        await w.command('File: Revert File');
    },
    async 'definition and uses'(w) {
        await w.go('shop.omg', 9, 32);
        await w.key('F12');
        await w.at('stock.omg', 5, 6);
        // There is one use, so that is where it goes.
        await w.key('Shift+F12');
        await w.at('shop.omg', 9, 30);
    },
    async rename(w, at) {
        await w.go('stock.omg', 5, 6);
        await w.key('F2');
        // VS Code selects the old name once more a moment after the box is there.
        const box = w.page.locator('.rename-box input');
        await w.wait('the new name in the box', async () => {
            await box.fill('cost_of', { timeout: 2000 });
            await sleep(300);
            return (await box.inputValue({ timeout: 1000 })) === 'cost_of';
        });
        await box.press('Enter');
        await w.wait('the new name', async () => (await w.read('.view-lines'))[0].includes('proc cost_of(name)'));
        await w.command('File: Save All');
        await w.wait('it in both files', () => readFileSync(at('stock.omg'), 'utf8') === STOCK.replace('price_of', 'cost_of')
            && readFileSync(at('shop.omg'), 'utf8') === SHOP.replace('price_of', 'cost_of'));
        writeFileSync(at('stock.omg'), STOCK);
        writeFileSync(at('shop.omg'), SHOP);
        await w.wait('the files as they were', async () => (await w.read('.view-lines'))[0].includes('proc price_of(name)'));
    },
    async run(w) {
        await w.go('shop.omg');
        await w.command('OMG: Run File');
        await w.see('.terminal-wrapper.active .xterm-rows', /together 29 \[\]/);
    },
    async 'run, and an error among the problems'(w) {
        await w.go('errors.omg');
        await w.command('OMG: Run File');
        await w.see('.terminal-wrapper.active .xterm-rows', /IndexError/);
        await w.command('View: Focus Problems');
        const place = await w.see('.markers-panel .monaco-list-row', /IndexError.*\[Ln \d+, Col \d+\]/);
        assert.match(place, /\[Ln 4, Col 18\]/);
        await w.page.locator('.markers-panel .monaco-list-row', { hasText: 'IndexError' }).first().dblclick();
        await w.at('errors.omg', 4, 18);
    }
};

const debugging = {
    async debug(w) {
        await w.go('shop.omg', 9, 9);
        await w.key('F9', 'F5');
        await w.stopped(9);
        await w.see('.debug-call-stack .monaco-list-row', /^total shop\.omg 9:/);
        await w.variable(/^name = "?apple"?$/);
        await w.variable(/^sum = 0$/);
        // Over the line, then into the proc of the other file, out of it, and on.
        await w.key('F10');
        await w.stopped(10);
        await w.variable(/^price = 5$/);
        await w.evaluate('price * basket[name]', /^15$/);
        await w.key('F5');
        await w.stopped(9);
        await w.variable(/^sum = 15$/);
        await w.key('F11');
        await w.see('.debug-call-stack .monaco-list-row', /^price_of stock\.omg 6:/);
        await w.stopped(6);
        await w.key('Shift+F11');
        await w.see('.debug-call-stack .monaco-list-row', /^total shop\.omg/);
    },
    async 'debug, to the end'(w) {
        await w.key('F5');
        await w.ended();
        await w.command('Terminal: Focus on Terminal View');
        await w.see('.terminal-wrapper.active .xterm-rows', /together 29/);
        await w.go('shop.omg', 9, 9);
        await w.key('F9');
        await w.wait('no breakpoint', async () => (await w.page.locator('.codicon-debug-breakpoint').count()) === 0);
    },
    async 'errors that nothing catches'(w) {
        await w.go('errors.omg');
        await w.key('F5');
        await w.stopped(4);
        await w.see('.exception-widget', /IndexError/);
        await w.variable(/^i = 2$/);
        await w.key('Shift+F5');
        await w.ended();
    },
    async 'launch.json'(w, at) {
        mkdirSync(at('.vscode'), { recursive: true });
        writeFileSync(at('.vscode/launch.json'), JSON.stringify({
            version: '0.2.0',
            configurations: [{
                type: 'omg', request: 'launch', name: 'With words', program: '${workspaceFolder}/shop.omg',
                args: ['one', 'two words'], stopOnEntry: true, console: 'internalConsole'
            }]
        }));
        await w.go('stock.omg');
        await w.key('F5');
        await w.stopped(15);
        await w.key('F5');
        await w.ended();
        await w.command('Debug Console: Focus on Debug Console View');
        await w.see('.repl .monaco-list-row', /\["one", "two words"\]/);
    },
    async 'a program that runs already'(w, at) {
        const file = at('waits.omg');
        writeFileSync(file, ';;;omg\nalloc turns := 0\nloop turns < 6000 {\n    turns += 1\n    sleep_ms(10)\n}\n');
        execFileSync(omg, ['--build', '--steps', file, at('waits')], { stdio: 'ignore' });
        const program = spawn(at('waits'), { stdio: 'ignore' });
        try {
            mkdirSync(at('.vscode'), { recursive: true });
            writeFileSync(at('.vscode/launch.json'), JSON.stringify({
                version: '0.2.0',
                configurations: [{ type: 'omg', request: 'attach', name: 'It', program: '${workspaceFolder}/waits', processId: '${command:pickProcess}' }]
            }));
            await w.go('waits.omg', 4, 5);
            await w.key('F9', 'F5');
            await w.page.locator('.quick-input-widget input[placeholder^="The program to look at"]').waitFor();
            await w.see('.quick-input-list .monaco-list-row', /\d+ \//);
            await w.type(at('waits'));
            await w.see('.quick-input-list .monaco-list-row.focused', new RegExp('^waits ?' + program.pid));
            await w.key('Enter');
            // First it stands where it was found: nearly always, it was asleep.
            await w.stopped('[45]');
            await w.key('F5');
            await w.stopped(4);
            await w.variable(/^turns = \d+$/);
            await w.key('Shift+F5');
            await w.ended();
            assert.equal(program.exitCode, null, 'it goes on without the debugger');
        } finally {
            program.kill();
            rmSync(at('.vscode'), { recursive: true, force: true });
        }
    }
};

/** Without `omg` on this computer. */
const alone = {
    async 'without omg: hover and the standard library'(w) {
        await w.go('library.omg', 3, 12);
        await w.hover(/proc reverse\(/);
        await w.key('F12');
        await w.see('.tab.active .label-name', /^list\.omg$/);
    },
    async 'without omg: F5 says what is missing'(w) {
        await w.go('library.omg');
        await w.key('F5');
        await w.see('.notification-toast', /Could not find the 'omg' binary/);
    }
};

/** With an omg-lsp that was built for this computer, and an omg-debug beside omg that is none. */
const own = {
    async 'omg.server.path: a server of its own'(w, at) {
        await w.go('shop.omg', 9, 32);
        await w.hover(/proc price_of\(name\).*The price of one\./);
        const running = execFileSync('ps', ['-axww', '-o', 'args='], { encoding: 'utf8' }).split('\n');
        assert.ok(running.includes(join(at('..'), 'omg-lsp') + ' --stdio'), 'it runs');
    },
    async 'omg.debug.path: a debugger that is not there'(w) {
        await w.go('shop.omg');
        await w.key('F5');
        await w.see('.notification-toast', /There is no debugger at .*nowhere/);
    }
};

// ---- What they need -------------------------------------------------------------

async function download() {
    const kept = join(root, 'out', 'code');
    const code = join(kept, 'VSCode-linux-x64', 'bin', 'code');
    if (existsSync(code)) return code;
    if (process.platform !== 'linux' || process.arch !== 'x64') throw new Error('Name a VS Code with --code: only the one for Linux on x86-64 is downloaded.');
    console.log('downloading VS Code into vscode/out/code');
    mkdirSync(kept, { recursive: true });
    const archive = join(kept, 'code.tar.gz');
    execFileSync('curl', ['-fsSL', '-o', archive, 'https://update.code.visualstudio.com/latest/linux-x64/stable']);
    execFileSync('tar', ['xzf', archive, '-C', kept]);
    rmSync(archive);
    return code;
}

async function screen() {
    if (process.env.DISPLAY) return undefined;
    const proc = spawn('Xvfb', ['-displayfd', '3', '-screen', '0', '1400x900x24'], { stdio: ['ignore', 'ignore', 'ignore', 'pipe'] });
    process.env.DISPLAY = ':' + await new Promise((done, failed) => {
        proc.on('error', failed);
        proc.stdio[3].once('data', (d) => done(String(d).trim()));
    });
    return proc;
}

const vsix = join(root, 'omg-language-support.vsix');
if (!existsSync(vsix)) throw new Error('There is no package yet: npm run package');
const shown = pictures || join(root, 'out', 'pictures');
let failed = 0;

/** Opens a window and does the parts of `what` in it, one after the other. */
async function session(what, code, options) {
    const names = Object.keys(what).filter((n) => only.length === 0 || only.some((o) => n.includes(o)));
    if (names.length === 0) return;
    const dir = mkdtempSync(join(tmpdir(), 'omg-code-'));
    const at = (name) => join(dir, 'project', name);
    let w;
    try {
        mkdirSync(at(''));
        for (const [name, text] of Object.entries(FILES)) writeFileSync(at(name), text);
        await install(code, dir, vsix);
        w = await Window.open({ code, dir, folder: at(''), ...await options(dir) });
        for (const name of names) {
            const began = Date.now();
            let error;
            try {
                await what[name](w, at);
            } catch (e) {
                error = e;
                failed++;
            }
            if (pictures || error) {
                mkdirSync(shown, { recursive: true });
                await w.picture(join(shown, name.replace(/[^a-z0-9.]+/gi, '-') + '.png'));
            }
            console.log((error ? '✖ ' : '✔ ') + name + ` (${((Date.now() - began) / 1000).toFixed(1)} s)` + (error ? '\n  ' + error.message : ''));
            if (error) await w.key('Escape', 'Escape');
        }
    } catch (e) {
        failed++;
        console.log('✖ ' + names[0] + ' and all after it: ' + e.message);
    } finally {
        await w?.close();
        rmSync(dir, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
    }
}

const xvfb = await screen();
try {
    const code = resolve(option('--code', '') || await download());
    console.log('VS Code ' + JSON.parse(readFileSync(join(dirname(code), '..', 'resources', 'app', 'package.json'), 'utf8')).version);
    await Promise.all([
        session(writing, code, () => ({ settings: { 'omg.path': omg } })),
        session(debugging, code, () => ({ settings: { 'omg.path': omg } })),
        session(alone, code, () => ({ env: { ...process.env, PATH: '/usr/bin:/bin' } })),
        session(own, code, (dir) => {
            execFileSync(omg, ['--build', 'tools/lsp/lsp.omg', join(dir, 'omg-lsp')], { cwd: join(root, '..'), stdio: 'ignore' });
            return { settings: { 'omg.path': omg, 'omg.server.path': join(dir, 'omg-lsp'), 'omg.debug.path': join(dir, 'nowhere') } };
        })
    ]);
} finally {
    xvfb?.kill();
}
console.log(failed ? `${failed} parts failed; pictures of them are in ${shown}` : 'all of it works');
process.exit(failed ? 1 : 0);
