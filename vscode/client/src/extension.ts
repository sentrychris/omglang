// The editor side of the OMG extension: starts the language server and the
// debugger, and adds the commands that need the `omg` binary (run, build,
// disassemble, REPL). Everything the editor knows about the language itself
// comes from the server, tools/lsp of the OMG repository (../../server).

import { execFile } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import {
    ExtensionContext, ProcessExecution, StatusBarAlignment, StatusBarItem, Task, TaskRevealKind,
    TaskScope, TextDocument, TextDocumentContentProvider, Uri, ViewColumn, commands, tasks,
    window, workspace
} from 'vscode';
import {
    LanguageClient, LanguageClientOptions, ServerOptions, TransportKind
} from 'vscode-languageclient/node';

import { registerDebugger } from './debugger';
import { findOmg, omgOrExplain, pathSetting } from './find';

let client: LanguageClient | undefined;
let status: StatusBarItem | undefined;

/** The OMG document a command applies to: the one given, else the active editor's. */
async function targetDocument(uri?: unknown): Promise<TextDocument | undefined> {
    let doc: TextDocument | undefined;
    if (uri instanceof Uri) doc = await workspace.openTextDocument(uri);
    else doc = window.activeTextEditor?.document;
    if (!doc || doc.languageId !== 'omg') {
        void window.showInformationMessage('Open an OMG file first.');
        return undefined;
    }
    if (doc.isUntitled) {
        void window.showInformationMessage('Save the file first: omg runs files from disk.');
        return undefined;
    }
    if (doc.isDirty && !(await doc.save())) return undefined;
    return doc;
}

function runTask(label: string, omg: string, args: string[], cwd: string, focus: boolean): void {
    const task = new Task(
        { type: 'omg', label },
        // A file opened on its own, with no folder, has no workspace to belong to.
        workspace.workspaceFolders?.length ? TaskScope.Workspace : TaskScope.Global,
        label,
        'omg',
        new ProcessExecution(omg, args, { cwd }),
        ['$omg', '$omg-traceback']
    );
    task.presentationOptions = { reveal: TaskRevealKind.Always, focus, clear: true, showReuseMessage: false };
    void tasks.executeTask(task);
}

async function runFile(uri?: Uri): Promise<void> {
    const doc = await targetDocument(uri);
    if (!doc) return;
    const file = doc.uri.fsPath;
    const omg = await omgOrExplain(file);
    if (!omg) return;
    const extra = workspace.getConfiguration('omg', doc.uri).get<string[]>('run.args', []);
    runTask('Run ' + path.basename(file), omg, [file, ...extra], path.dirname(file), true);
}

async function buildFile(uri?: Uri): Promise<void> {
    const doc = await targetDocument(uri);
    if (!doc) return;
    const file = doc.uri.fsPath;
    const omg = await omgOrExplain(file);
    if (!omg) return;
    const targets = [
        { label: 'Native executable', description: 'for this machine', target: '' },
        { label: 'Linux x86-64', description: '--target linux-x64', target: 'linux-x64' },
        { label: 'Linux on ARM', description: '--target linux-arm64', target: 'linux-arm64' },
        { label: 'Windows x86-64', description: '--target windows-x64', target: 'windows-x64' },
        { label: "macOS on Apple's processors", description: '--target macos-arm64', target: 'macos-arm64' },
        { label: 'Through a C compiler', description: '--target c', target: 'c' }
    ];
    const pick = await window.showQuickPick(targets, { placeHolder: 'Build ' + path.basename(file) + ' for' });
    if (!pick) return;
    // omg names the output itself: the file without .omg, plus .exe for Windows.
    const args = ['--build', file];
    if (pick.target) args.push('--target', pick.target);
    runTask('Build ' + path.basename(file), omg, args, path.dirname(file), false);
}

const DISASM_SCHEME = 'omg-disasm';

class Disassembly implements TextDocumentContentProvider {
    provideTextDocumentContent(uri: Uri): Promise<string> {
        const file = uri.query;
        const omg = findOmg(file);
        return new Promise((resolve) => {
            execFile(omg.path, ['--disasm', file], { maxBuffer: 64 * 1024 * 1024 }, (err, stdout, stderr) => {
                if (err && !stdout) resolve(String(stderr || err.message));
                else resolve(stdout);
            });
        });
    }
}

async function disassemble(uri?: Uri): Promise<void> {
    let file: string | undefined;
    if (uri instanceof Uri && uri.fsPath.toLowerCase().endsWith('.omgb')) file = uri.fsPath;
    else file = (await targetDocument(uri))?.uri.fsPath;
    if (!file) return;
    if (!(await omgOrExplain(file))) return;
    const view = Uri.from({ scheme: DISASM_SCHEME, path: '/' + path.basename(file) + '.disasm', query: file });
    const doc = await workspace.openTextDocument(view);
    await window.showTextDocument(doc, { viewColumn: ViewColumn.Beside, preview: true, preserveFocus: true });
}

async function openRepl(): Promise<void> {
    const near = window.activeTextEditor?.document.uri.fsPath;
    const omg = await omgOrExplain(near);
    if (!omg) return;
    const cwd = workspace.workspaceFolders?.[0]?.uri.fsPath;
    window.createTerminal({ name: 'OMG REPL', shellPath: omg, cwd }).show();
}

/**
 * The language server is part of the extension: tools/lsp, compiled to JavaScript,
 * so it needs no `omg`. If there is one, its standard library counts. A server that
 * was built for this computer can be named in the settings.
 */
function serverOptions(context: ExtensionContext): ServerOptions {
    const own = pathSetting('server.path');
    if (own) return { command: own, transport: TransportKind.stdio };
    const omg = findOmg();
    let args: string[] = [];
    try {
        // Behind a link in ~/bin or so there is the folder with std/ in it.
        if (omg.found) args = ['--omg', fs.realpathSync(omg.path)];
    } catch {
        // Then it is the library that the extension has.
    }
    return { module: context.asAbsolutePath(path.join('out', 'server.js')), args, transport: TransportKind.stdio };
}

let starting: Promise<void> = Promise.resolve();

/** Starts the server, or another one in place of the one that runs. One at a time. */
function startClient(context: ExtensionContext): Promise<void> {
    starting = starting.then(async () => {
        const old = client;
        client = undefined;
        // One that is broken cannot be stopped, and that is fine.
        await old?.stop().catch(() => undefined);
        const clientOptions: LanguageClientOptions = {
            // The server says itself which files it wants to hear about when they change.
            documentSelector: [{ scheme: 'file', language: 'omg' }, { scheme: 'untitled', language: 'omg' }]
        };
        client = new LanguageClient('omg', 'OMG Language Server', serverOptions(context), clientOptions);
        // It has told the user itself if this goes wrong.
        await client.start().catch(() => undefined);
    });
    return starting;
}

function refreshStatus(): void {
    if (!status) return;
    const editor = window.activeTextEditor;
    if (!editor || editor.document.languageId !== 'omg') {
        status.hide();
        return;
    }
    const omg = findOmg(editor.document.uri.fsPath);
    status.text = omg.found ? '$(play) OMG' : '$(warning) OMG';
    status.tooltip = omg.found
        ? 'Run this file with ' + omg.path
        : "The 'omg' binary was not found. Set omg.path in the settings to run files from here.";
    status.command = omg.found ? 'omg.run' : { title: 'Settings', command: 'workbench.action.openSettings', arguments: ['omg.path'] };
    status.show();
}

export function activate(context: ExtensionContext): void {
    void startClient(context);

    status = window.createStatusBarItem(StatusBarAlignment.Right, 90);
    status.name = 'OMG';
    refreshStatus();

    context.subscriptions.push(
        status,
        commands.registerCommand('omg.run', runFile),
        commands.registerCommand('omg.build', buildFile),
        commands.registerCommand('omg.disassemble', disassemble),
        commands.registerCommand('omg.repl', openRepl),
        commands.registerCommand('omg.restartServer', () => startClient(context)),
        ...registerDebugger(targetDocument),
        workspace.registerTextDocumentContentProvider(DISASM_SCHEME, new Disassembly()),
        window.onDidChangeActiveTextEditor(refreshStatus),
        workspace.onDidChangeConfiguration((e) => {
            if (e.affectsConfiguration('omg.path')) refreshStatus();
            if (e.affectsConfiguration('omg.path') || e.affectsConfiguration('omg.server.path')) void startClient(context);
        }),
        { dispose: () => { void client?.stop(); } }
    );
}

export function deactivate(): Thenable<void> | undefined {
    return client?.stop();
}
