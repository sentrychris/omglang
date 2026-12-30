var _line = '';
var process = {
    stdout: { write(s) { _line += s; let k; while ((k = _line.indexOf('\n')) >= 0) { console.log(_line.slice(0, k)); _line = _line.slice(k + 1); } return true; } },
    stderr: { write(s) { for (const l of String(s).replace(/\n$/, '').split('\n')) console.log('ERR ' + l); return true; } },
    exit(n) { console.log('EXIT ' + n); throw new Error('exit ' + n); },
    argv: ['node', 'x'], env: {}, cwd() { return '/'; }, uptime() { return 1; }, hrtime: Object.assign(() => [1, 1], { bigint: () => 1n }), on() {}, platform: 'linux', pid: 1, exitCode: undefined,
};
