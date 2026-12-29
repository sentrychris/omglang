// Finds the programs of OMG that belong to a file: `omg` itself, and `omg-debug`.

import * as fs from 'fs';
import * as path from 'path';
import { commands, env, Uri, window, workspace } from 'vscode';

const EXE = process.platform === 'win32' ? '.exe' : '';

export function isFile(p: string): boolean {
    try {
        return fs.statSync(p).isFile();
    } catch {
        return false;
    }
}

/** The path that a setting holds, with `~` and paths from the first folder put in full. "" if it is empty. */
export function pathSetting(name: string): string {
    let p = workspace.getConfiguration('omg').get<string>(name, '').trim();
    if (!p) return '';
    if (p.startsWith('~')) p = path.join(process.env.HOME ?? process.env.USERPROFILE ?? '', p.slice(1));
    const folder = workspace.workspaceFolders?.[0]?.uri.fsPath;
    if (!path.isAbsolute(p) && folder) p = path.join(folder, p);
    return p;
}

function onPath(name: string): string | undefined {
    for (const dir of (process.env.PATH ?? '').split(path.delimiter)) {
        if (dir && isFile(path.join(dir, name + EXE))) return path.join(dir, name + EXE);
    }
    return undefined;
}

/** The nearest `name` in `near` or a folder above it. */
function above(near: string, name: string): string | undefined {
    for (let dir = near; ; dir = path.dirname(dir)) {
        if (isFile(path.join(dir, name))) return path.join(dir, name);
        if (path.dirname(dir) === dir) return undefined;
    }
}

/**
 * Where `omg` is: the `omg.path` setting, else `bin/omg` in the folder
 * of the file or any folder above it (the layout of the OMG repository
 * itself), else in a workspace folder, else whatever PATH finds.
 */
export function findOmg(near?: string): { path: string; found: boolean } {
    const set = pathSetting('path');
    if (set) return { path: set, found: isFile(set) };
    const starts = (workspace.workspaceFolders ?? []).map((f) => f.uri.fsPath);
    if (near) starts.unshift(path.dirname(near));
    for (const start of starts) {
        const found = above(start, path.join('bin', 'omg' + EXE));
        if (found) return { path: found, found: true };
    }
    const found = onPath('omg');
    return { path: found ?? 'omg' + EXE, found: found !== undefined };
}

export async function omgOrExplain(near?: string): Promise<string | undefined> {
    const omg = findOmg(near);
    if (omg.found) return omg.path;
    const pick = await window.showErrorMessage(
        "Could not find the 'omg' binary. Put it on your PATH, or set its location in the settings.",
        'Open Settings'
    );
    if (pick) void commands.executeCommand('workbench.action.openSettings', 'omg.path');
    return undefined;
}

/**
 * How the debugger is started: the `omg.debug.path` setting, else `omg-debug`
 * beside `omg`, else its source in the repository that this `omg` lies in, else
 * whatever PATH finds. The debugger knows how a program looks from the inside, so
 * the one that came with this `omg` goes first.
 */
export function findDebugger(omg: string): string[] | undefined {
    const run = (file: string) => (file.endsWith('.omg') ? [omg, file] : [file]);
    const set = pathSetting('debug.path');
    if (set) return isFile(set) ? run(set) : undefined;
    let real = omg;
    try {
        real = fs.realpathSync(omg);
    } catch {
        // It stays what it is.
    }
    for (const dir of [path.dirname(omg), path.dirname(real)]) {
        if (isFile(path.join(dir, 'omg-debug' + EXE))) return [path.join(dir, 'omg-debug' + EXE)];
    }
    const source = path.join(path.dirname(real), '..', 'tools', 'debugger', 'debug.omg');
    if (isFile(source)) return run(path.normalize(source));
    const found = onPath('omg-debug');
    return found ? [found] : undefined;
}

export const DEBUGGER_HELP = 'https://github.com/sentrychris/omglang/blob/main/docs/07-debugging.md#going-through-a-program-line-by-line';

export async function explainDebugger(): Promise<void> {
    const set = pathSetting('debug.path');
    const pick = await window.showErrorMessage(
        set
            ? `There is no debugger at ${set}, where the setting omg.debug.path says that it is.`
            : "Could not find 'omg-debug', the debugger of OMG. It belongs beside 'omg'; in the source of OMG it is built with " +
              "'omg --build tools/debugger/debug.omg omg-debug'.",
        'Open Settings', 'How to Get It'
    );
    if (pick === 'Open Settings') void commands.executeCommand('workbench.action.openSettings', 'omg.debug.path');
    if (pick === 'How to Get It') void env.openExternal(Uri.parse(DEBUGGER_HELP));
}
