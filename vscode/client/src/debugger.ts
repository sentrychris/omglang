// The debugger in VS Code. The work is done by omg-debug (tools/debugger of the OMG
// repository), which speaks the Debug Adapter Protocol. This file finds it, starts it
// and fills in what a configuration leaves out.

import { execFile } from 'child_process';
import * as path from 'path';
import {
    CancellationToken, DebugAdapterDescriptor, DebugAdapterDescriptorFactory, DebugAdapterExecutable, DebugConfiguration,
    DebugConfigurationProvider, DebugConfigurationProviderTriggerKind, DebugSession, Disposable, TextDocument, WorkspaceFolder, commands, debug,
    window, workspace
} from 'vscode';

import { explainDebugger, findDebugger, isFile, omgOrExplain } from './find';

const TYPE = 'omg';

function launchOf(file: string): DebugConfiguration {
    return { type: TYPE, request: 'launch', name: 'Debug ' + path.basename(file), program: file };
}

class Configurations implements DebugConfigurationProvider {
    /** What the list of configurations offers without a launch.json. */
    provideDebugConfigurations(): DebugConfiguration[] {
        return [{ type: TYPE, request: 'launch', name: 'Debug this OMG file', program: '${file}' }];
    }

    /** F5 without a launch.json comes with nothing in it: that means the file one is looking at. */
    resolveDebugConfiguration(_folder: WorkspaceFolder | undefined, config: DebugConfiguration): DebugConfiguration | undefined {
        if (!config.request && !config.name) {
            const doc = window.activeTextEditor?.document;
            if (doc?.languageId !== 'omg') return undefined;
            if (doc.isUntitled) {
                void window.showInformationMessage('Save the file first: omg runs files from disk.');
                return undefined;
            }
            config = launchOf(doc.uri.fsPath);
        }
        if (config.request === 'launch') {
            config.program ??= '${file}';
            // As "Run File" does: in the folder of the program, in a terminal that it can read from.
            config.console ??= 'integratedTerminal';
            config.args ??= workspace.getConfiguration('omg').get<string[]>('run.args', []);
        }
        return config;
    }

    /** By now `${file}` and the like are paths. */
    async resolveDebugConfigurationWithSubstitutedVariables(
        folder: WorkspaceFolder | undefined, config: DebugConfiguration, _token?: CancellationToken
    ): Promise<DebugConfiguration | undefined> {
        if (typeof config.program !== 'string' || !config.program) {
            void window.showErrorMessage('The configuration has to say in "program" which file to debug.');
            return undefined;
        }
        if (!path.isAbsolute(config.program) && folder) config.program = path.join(folder.uri.fsPath, config.program);
        if (!isFile(config.program)) {
            void window.showErrorMessage('There is no file ' + config.program + ' to debug.');
            return undefined;
        }
        if (config.request === 'launch') config.cwd ??= path.dirname(config.program);
        const omg = await omgOrExplain(config.program);
        if (!omg) return undefined;
        if (!findDebugger(omg)) {
            void explainDebugger();
            return undefined;
        }
        return config;
    }
}

class Adapter implements DebugAdapterDescriptorFactory {
    async createDebugAdapterDescriptor(session: DebugSession): Promise<DebugAdapterDescriptor | undefined> {
        const omg = await omgOrExplain(session.configuration.program);
        const start = omg ? findDebugger(omg) : undefined;
        if (!omg || !start) return undefined;
        // It builds the program with the `omg` that it finds in PATH, if there is none beside it.
        const name = Object.keys(process.env).find((k) => k.toUpperCase() === 'PATH') ?? 'PATH';
        const found = path.isAbsolute(omg) ? path.dirname(omg) + path.delimiter + (process.env[name] ?? '') : process.env[name] ?? '';
        return new DebugAdapterExecutable(start[0], [...start.slice(1), '--dap'], { env: { [name]: found } });
    }
}

/** Asks which of the running programs is meant, for `"processId": "${command:pickProcess}"`. */
async function pickProcess(): Promise<string | undefined> {
    const list = new Promise<string>((resolve) => {
        execFile('ps', ['-axww', '-o', 'pid=,args='], { maxBuffer: 16 * 1024 * 1024 }, (err, stdout) => resolve(err ? '' : stdout));
    });
    const items = list.then((text) => text.split('\n').flatMap((line) => {
        const m = /^\s*(\d+)\s+(.+)$/.exec(line);
        // Not the threads of the kernel, nor what asks for the list.
        return m && !m[2].startsWith('[') && !m[2].startsWith('ps -axww') ? [{ label: path.basename(m[2].split(' ')[0]), description: m[1], detail: m[2] }] : [];
    }).reverse());
    const pick = await window.showQuickPick(items, { placeHolder: 'The program to look at, built with `omg --build --steps`', matchOnDescription: true, matchOnDetail: true });
    return pick?.description;
}

export function registerDebugger(target: (uri?: unknown) => Promise<TextDocument | undefined>): Disposable[] {
    const configurations = new Configurations();
    return [
        debug.registerDebugConfigurationProvider(TYPE, configurations),
        debug.registerDebugConfigurationProvider(TYPE, configurations, DebugConfigurationProviderTriggerKind.Dynamic),
        debug.registerDebugAdapterDescriptorFactory(TYPE, new Adapter()),
        commands.registerCommand('omg.pickProcess', pickProcess),
        commands.registerCommand('omg.debug', async (uri?: unknown) => {
            const doc = await target(uri);
            if (doc) await debug.startDebugging(workspace.getWorkspaceFolder(doc.uri), launchOf(doc.uri.fsPath));
        })
    ];
}
