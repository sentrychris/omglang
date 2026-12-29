// A real VS Code with the packaged extension in it, and somebody who uses it with the
// keyboard. Playwright talks to its window as it does to a page; what is on the screen is
// what the checks read.

import { execFile, spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';

const { chromium } = createRequire(import.meta.url)('playwright');

const SETTINGS = {
    // Nothing but the extension: no questions, no news, no other helpers.
    'security.workspace.trust.enabled': false,
    'workbench.startupEditor': 'none',
    'workbench.secondarySideBar.defaultVisibility': 'hidden',
    'workbench.tips.enabled': false,
    'chat.disableAIFeatures': true,
    'telemetry.telemetryLevel': 'off',
    'update.mode': 'none',
    'extensions.autoCheckUpdates': false,
    'extensions.ignoreRecommendations': true,
    'git.enabled': false,
    'workbench.colorTheme': 'OMG Dark',
    // Then the letters in a terminal are in the page, and can be read.
    'terminal.integrated.gpuAcceleration': 'off',
    'terminal.integrated.shellIntegration.enabled': false
};

/** Installs the extension from `vsix` into a VS Code of its own below `dir`. */
export async function install(code, dir, vsix) {
    mkdirSync(join(dir, 'user', 'User'), { recursive: true });
    const said = await new Promise((done) => {
        execFile(code, [...own(dir), '--install-extension', vsix], (_error, stdout, stderr) => done(stdout + stderr));
    });
    if (!/successfully installed/.test(said)) throw new Error('the extension cannot be installed: ' + said);
}

const own = (dir) => ['--no-sandbox', '--user-data-dir', join(dir, 'user'), '--extensions-dir', join(dir, 'extensions')];

const named = (file) => new RegExp('^' + file.replace('.', '\\.') + '$');

export class Window {
    /** Opens `folder`. `env` replaces the environment, `settings` come on top of ours. */
    static async open({ code, dir, folder, settings = {}, env = process.env }) {
        writeFileSync(join(dir, 'user', 'User', 'settings.json'), JSON.stringify({ ...SETTINGS, ...settings }, null, 4));
        const port = join(dir, 'user', 'DevToolsActivePort');
        if (existsSync(port)) writeFileSync(port, '');
        // The program itself, not the script in bin/ that starts it and ends.
        const program = join(dirname(dirname(code)), 'code');
        const proc = spawn(program, [...own(dir), '--remote-debugging-port=0', '--disable-gpu', '--password-store=basic', '--new-window', folder], { env, stdio: 'ignore' });
        const self = new Window(proc);
        await self.wait('the window', () => existsSync(port) && readFileSync(port, 'utf8').includes('\n'), 40000);
        self.browser = await chromium.connectOverCDP('http://127.0.0.1:' + readFileSync(port, 'utf8').split('\n')[0]);
        await self.wait('its page', async () => {
            for (const c of self.browser.contexts()) for (const p of c.pages()) if (await p.locator('.monaco-workbench').count()) self.page = p;
            return self.page !== undefined;
        }, 40000);
        await self.page.locator('.statusbar').waitFor();
        return self;
    }

    constructor(proc) { this.proc = proc; }

    async close() {
        const gone = new Promise((resolve) => this.proc.on('exit', resolve));
        await this.browser?.close().catch(() => undefined);
        this.proc.kill();
        await Promise.race([gone, sleep(10000)]);
        if (this.proc.exitCode === null && this.proc.signalCode === null) this.proc.kill('SIGKILL');
    }

    /** Until `ready` gives something. What it gave is the answer. */
    async wait(what, ready, ms = 10000) {
        const end = Date.now() + ms;
        let last;
        for (;;) {
            try {
                const got = await ready();
                if (got) return got;
            } catch (e) {
                last = e;
            }
            if (Date.now() > end) throw new Error('waited in vain for ' + what + (last ? ': ' + last.message : ''));
            await sleep(100);
        }
    }

    async key(...keys) { for (const k of keys) await this.page.keyboard.press(k); }
    async type(text) { await this.page.keyboard.type(text, { delay: 25 }); }

    /** The text of all that fits, in the order of the screen, spaces as one. */
    async read(css) {
        const all = await this.page.locator(css).allInnerTexts();
        return all.map((t) => t.replace(/[\s\u00a0]+/g, ' ').trim());
    }
    async see(css, pattern, ms) {
        let last = [];
        return this.wait(pattern + ' in ' + css, async () => {
            last = await this.read(css);
            return last.find((t) => pattern.test(t));
        }, ms).catch((e) => { throw new Error(e.message + '; there is ' + JSON.stringify(last).slice(0, 1500)); });
    }

    /** Runs a command by the name that it has in the list of them. */
    async command(title) {
        await this.key('Control+Shift+P');
        await this.page.locator('.quick-input-widget input').first().waitFor();
        await this.type(title);
        await this.see('.quick-input-list .monaco-list-row.focused', new RegExp(title.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i'));
        await this.key('Enter');
    }

    /** Opens a file at the top of the folder, and goes to the line and column (from 1). */
    async go(file, line = 1, column = 1) {
        await this.key('Control+Shift+E');
        await this.page.locator('.explorer-folders-view .monaco-list-row', { hasText: file }).first().dblclick({ timeout: 10000 });
        await this.see('.tab.active .label-name', named(file));
        await this.key('Control+G');
        await this.page.locator('.quick-input-widget input').first().waitFor();
        await this.type(`${line}:${column}`);
        await this.key('Enter');
        await this.at(file, line, column);
    }
    async at(file, line, column) {
        await this.see('.tab.active .label-name', named(file));
        await this.see('.statusbar-item', new RegExp(`Ln ${line}, Col ${column}\\b`));
    }

    /** What is said about the name at the cursor. Asked again until the server has started. */
    async hover(pattern) {
        await this.wait(pattern + ' about the name', async () => {
            await this.key('Control+K', 'Control+I');
            return this.see('.monaco-hover', pattern, 1500).finally(() => this.key('Escape'));
        });
    }

    /** Saves the file in front, and gives what is on the disk then. */
    async saved(file) {
        await this.key('Control+S');
        let pressed = Date.now();
        await this.wait('the file to be saved', async () => {
            if ((await this.page.locator('.tab.active.dirty').count()) === 0) return true;
            // A key that comes while the list of commands is closing is lost.
            if (Date.now() - pressed > 2000) {
                await this.key('Control+S');
                pressed = Date.now();
            }
            return false;
        });
        return readFileSync(file, 'utf8');
    }

    /** Until the program stands still at that line, and the editor shows it. */
    async stopped(line) {
        await this.wait('a stop', () => this.page.locator('.debug-toolbar .codicon-debug-continue').isVisible());
        await this.see('.statusbar-item', new RegExp(`Ln ${line}, `));
        await this.page.locator('.debug-top-stack-frame-column, .debug-top-stack-frame-line').first().waitFor();
    }
    /** One of the variables there. The first time VS Code leaves the lists closed. */
    async variable(pattern) {
        if (!(await this.page.locator('.debug-variables').isVisible())) await this.key('Control+Shift+D');
        const closed = this.page.locator('.debug-variables .monaco-list-row[aria-expanded="false"]', { hasText: /^(Variables|File)$/ });
        return this.wait('the variable ' + pattern, async () => {
            if (await closed.count()) await closed.first().click();
            return (await this.read('.debug-variables .monaco-list-row')).find((t) => pattern.test(t));
        });
    }
    /** Types something into the Debug Console, and waits for the answer. */
    async evaluate(text, pattern) {
        await this.command('Debug Console: Focus on Debug Console View');
        await this.wait('the console', () => this.page.locator('.repl-input-wrapper .monaco-editor.focused').count());
        await this.type(text);
        await this.key('Escape', 'Enter');
        return this.see('.repl .monaco-list-row', pattern);
    }
    async ended() { await this.wait('the end of the program', async () => !(await this.page.locator('.debug-toolbar').isVisible())); }

    async picture(file) { await this.page.screenshot({ path: file }); }
}
