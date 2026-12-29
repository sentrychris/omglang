// An editor for the tests and for scripts/preview.mjs: it starts the server of the
// extension as VS Code does, and talks to it over stdio.

import { ChildProcessByStdio, spawn } from 'node:child_process';
import { Readable, Writable } from 'node:stream';
import { pathToFileURL } from 'node:url';

export interface Published {
    uri: string;
    version?: number;
    diagnostics: {
        message: string; code: string; severity: number;
        range: { start: { line: number; character: number }; end: { line: number; character: number } };
    }[];
}

export const uriOf = (file: string): string => pathToFileURL(file).toString();

export class Client {
    private buffer = Buffer.alloc(0);
    private nextId = 1;
    private readonly waiting = new Map<number, (result: unknown) => void>();
    private readonly notified: { method: string; params: unknown }[] = [];
    private readonly listeners: (() => void)[] = [];

    readonly proc: ChildProcessByStdio<Writable, Readable, null>;

    constructor(server: string, args: string[] = []) {
        this.proc = spawn(process.execPath, [server, ...args, '--stdio'], { stdio: ['pipe', 'pipe', 'inherit'] });
        this.proc.stdout.on('data', (chunk: Buffer) => {
            this.buffer = Buffer.concat([this.buffer, chunk]);
            for (;;) {
                const head = this.buffer.indexOf('\r\n\r\n');
                if (head < 0) return;
                const m = /Content-Length: (\d+)/i.exec(this.buffer.subarray(0, head).toString());
                if (!m) throw new Error('bad header');
                const end = head + 4 + Number(m[1]);
                if (this.buffer.length < end) return;
                const msg = JSON.parse(this.buffer.subarray(head + 4, end).toString());
                this.buffer = this.buffer.subarray(end);
                if (msg.id !== undefined && msg.method === undefined) {
                    this.waiting.get(msg.id)?.(msg.error !== undefined ? msg.error : msg.result);
                    this.waiting.delete(msg.id);
                } else if (msg.id !== undefined) {
                    // A request from the server (configuration, capability registration).
                    this.write({ jsonrpc: '2.0', id: msg.id, result: msg.method === 'workspace/configuration' ? [null] : null });
                } else {
                    this.notified.push({ method: msg.method, params: msg.params });
                    for (const l of this.listeners.splice(0)) l();
                }
            }
        });
    }

    private write(msg: unknown): void {
        const body = Buffer.from(JSON.stringify(msg));
        this.proc.stdin.write('Content-Length: ' + body.length + '\r\n\r\n');
        this.proc.stdin.write(body);
    }

    request<T>(method: string, params: unknown): Promise<T> {
        const id = this.nextId++;
        return new Promise((resolve) => {
            this.waiting.set(id, resolve as (r: unknown) => void);
            this.write({ jsonrpc: '2.0', id, method, params });
        });
    }

    notify(method: string, params: unknown): void {
        this.write({ jsonrpc: '2.0', method, params });
    }

    /** The next notification that passes the test, among those already in and those to come. */
    async until<T>(method: string, pass: (params: T) => boolean): Promise<T> {
        const deadline = Date.now() + 10000;
        for (;;) {
            const i = this.notified.findIndex((n) => n.method === method && pass(n.params as T));
            if (i >= 0) return this.notified.splice(i, 1)[0].params as T;
            if (Date.now() > deadline) throw new Error('timed out waiting for ' + method);
            await new Promise<void>((resolve) => {
                const t = setTimeout(resolve, 200);
                this.listeners.push(() => { clearTimeout(t); resolve(); });
            });
        }
    }

    /** The start of a conversation about the files in `dir`. */
    async begin<T>(dir: string): Promise<T> {
        const answer = await this.request<T>('initialize', {
            processId: process.pid,
            rootUri: uriOf(dir),
            workspaceFolders: [{ uri: uriOf(dir), name: 'test' }],
            capabilities: { workspace: { configuration: true }, textDocument: { publishDiagnostics: { versionSupport: true } } }
        });
        this.notify('initialized', {});
        return answer;
    }

    /** The end of it: the exit code. */
    async end(): Promise<number | null> {
        const code = new Promise<number | null>((resolve) => this.proc.on('exit', resolve));
        await this.request('shutdown', null);
        this.notify('exit', null);
        return code;
    }
}
