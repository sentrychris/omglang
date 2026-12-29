// Runs the language server of OMG in node.
//
// The server is tools/lsp, written in OMG. The build compiles it to JavaScript
// (out/omg-lsp.js), so it works on every system without `omg`. A program in OMG
// goes straight on and waits where it has to, and node cannot wait for a pipe, so
// the server runs on a thread of its own. This thread has the pipes: it passes on
// what the editor writes, and what the server answers. What the server does in a
// second process elsewhere (tools/lsp/kinds.omg) is one more thread here.
//
//     node server.js [--omg PATH]
//
// PATH is the `omg` whose standard library counts. Without it, or if that has none,
// it is the copy beside this file.

import * as path from 'node:path';
import { MessageChannel, MessagePort, Worker, isMainThread, receiveMessageOnPort, workerData } from 'node:worker_threads';

/** What goes from thread to thread: bytes for a handle, or none at the end. */
interface Mail {
    handle: number;
    bytes: Uint8Array | null;
}
/** What a thread wants: to write, a second thread, the end of that. */
type Wish = { write: number; bytes: Uint8Array } | { start: number; folder: string } | { stop: number };

interface ThreadData {
    port: MessagePort;
    /** Counts what has been sent to the thread, so that it can sleep until there is more. */
    bell: Int32Array;
    omg: string;
    folder: string;
    second: boolean;
}

const INPUT = 0;
const OUTPUT = 1;
const FIRST_SECOND = 10;

if (isMainThread) main();
else thread(workerData as ThreadData);

// ---- The thread with the pipes ------------------------------------------------

interface Running {
    worker: Worker;
    send(handle: number, bytes: Uint8Array | null): void;
}

function main(): void {
    const at = process.argv.indexOf('--omg');
    const omg = at > 0 && process.argv[at + 1] ? process.argv[at + 1] : path.join(__dirname, 'omg');
    const seconds = new Map<number, Running>();

    const run = (folder: string, second: boolean, hear: (wish: Wish) => void, ended: (code: number) => void): Running => {
        const { port1, port2 } = new MessageChannel();
        const bell = new Int32Array(new SharedArrayBuffer(4));
        const data: ThreadData = { port: port2, bell, omg, folder, second };
        const worker = new Worker(__filename, {
            workerData: data,
            transferList: [port2],
            // Deeply nested programs need it: the server reads them by recursion.
            resourceLimits: { stackSizeMb: 32 }
        });
        port1.on('message', hear);
        worker.on('error', (e) => { process.stderr.write('omg-lsp: ' + (e instanceof Error ? e.stack ?? e.message : String(e)) + '\n'); });
        worker.on('exit', (code) => {
            // Its last words can still be on their way.
            for (let last = receiveMessageOnPort(port1); last; last = receiveMessageOnPort(port1)) hear((last as { message: Wish }).message);
            port1.close();
            ended(code);
        });
        return {
            worker,
            send(handle, bytes) {
                port1.postMessage({ handle, bytes } satisfies Mail);
                Atomics.add(bell, 0, 1);
                Atomics.notify(bell, 0);
            }
        };
    };

    const server = run(__dirname, false, (wish) => {
        if ('start' in wish) {
            const handle = wish.start;
            seconds.set(handle, run(wish.folder, true, (w) => {
                if ('write' in w) server.send(handle, w.bytes);
            }, () => {
                if (seconds.delete(handle)) server.send(handle, null);
            }));
        } else if ('stop' in wish) {
            const second = seconds.get(wish.stop);
            seconds.delete(wish.stop);
            void second?.worker.terminate();
        } else if (wish.write === OUTPUT) {
            process.stdout.write(wish.bytes);
        } else {
            seconds.get(wish.write)?.send(INPUT, wish.bytes);
        }
    }, (code) => {
        // What has been written goes out before the end.
        process.stdout.write('', () => process.exit(code));
    });

    process.stdin.on('data', (chunk: Buffer) => server.send(INPUT, Uint8Array.from(chunk)));
    process.stdin.on('end', () => server.send(INPUT, null));
    process.stdin.on('error', () => server.send(INPUT, null));
    // Nobody reads what the server says any more.
    process.stdout.on('error', () => process.exit(1));
}

// ---- A thread with a server ---------------------------------------------------

/** How the runtime of OMG keeps bytes: an array and how much of it counts. */
interface OmgBytes {
    a: Uint8Array;
    n: number;
}
type Proc = { fn: (...args: unknown[]) => unknown };
interface Program {
    procs: Map<string, Proc>;
    bytes(from: Uint8Array): OmgBytes;
    proc(name: string, count: number, fn: (...args: never[]) => unknown): Proc;
}

function thread(data: ThreadData): void {
    const waiting = new Map<number, (Uint8Array | null)[]>();
    const letters = (handle: number): (Uint8Array | null)[] => {
        let some = waiting.get(handle);
        if (!some) waiting.set(handle, some = []);
        return some;
    };
    const collect = (): void => {
        for (;;) {
            const got = receiveMessageOnPort(data.port) as { message: Mail } | undefined;
            if (!got) return;
            letters(got.message.handle).push(got.message.bytes);
        }
    };
    const poll = (handles: number[], ms: number): number[] => {
        const until = ms < 0 ? Infinity : performance.now() + ms;
        for (;;) {
            // Before looking, so that nothing that comes meanwhile is slept through.
            const seen = Atomics.load(data.bell, 0);
            collect();
            const ready = handles.filter((h) => letters(h).length > 0);
            const left = until - performance.now();
            if (ready.length > 0 || left <= 0) return ready;
            Atomics.wait(data.bell, 0, seen, left);
        }
    };
    const post = (wish: Wish): void => data.port.postMessage(wish);

    // The program sees a system in which it is a file beside `omg`.
    const system = Object.create(process, {
        argv: { value: [data.omg, 'omg-lsp'] },
        cwd: { value: () => data.folder }
    }) as NodeJS.Process;
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const load = require('./omg-lsp.js') as (process: NodeJS.Process, require: NodeJS.Require) => Program;
    const program = load(system, require);

    let last = FIRST_SECOND;
    const host = new Map<string, unknown>([
        ['poll', program.proc('poll', 2, poll)],
        ['read', program.proc('read', 1, (handle: number) => {
            poll([handle], -1);
            const all = letters(handle);
            const parts: Uint8Array[] = [];
            while (all.length > 0 && all[0] !== null) parts.push(all.shift() as Uint8Array);
            // The end stays where it is: whoever reads again is told once more.
            return program.bytes(parts.length === 1 ? parts[0] : Buffer.concat(parts));
        })],
        ['write', program.proc('write', 2, (handle: number, b: OmgBytes) => {
            post({ write: handle, bytes: b.a.slice(0, b.n) });
            return null;
        })],
        ['start', program.proc('start', 1, (folder: string) => {
            const handle = last++;
            post({ start: handle, folder });
            return new Map([['process', handle], ['stdin', handle], ['stdout', handle]]);
        })],
        ['stop', program.proc('stop', 1, (handle: number) => {
            post({ stop: handle });
            waiting.delete(handle);
            return null;
        })]
    ]);
    const serve = program.procs.get('serve');
    if (!serve) throw new Error('out/omg-lsp.js has no proc `serve`');
    process.exit(serve.fn(host, INPUT, OUTPUT, data.second) as number);
}
