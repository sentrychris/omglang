// Uint8Array to and from base64 and hex, getOrInsert
function t(f) { try { const r = f(); console.log(r instanceof Uint8Array ? 'bytes ' + [...r] : JSON.stringify(r)); } catch (e) { console.log(e.name); } }
const bytes = new Uint8Array([0, 1, 2, 250, 251, 252, 253, 254, 255]);
for (let n = 0; n <= 9; n++) {
    const b = bytes.subarray(9 - n);
    t(() => b.toBase64()); t(() => b.toBase64({ alphabet: 'base64url' })); t(() => b.toBase64({ omitPadding: true })); t(() => b.toHex());
    t(() => Uint8Array.fromBase64(b.toBase64())); t(() => Uint8Array.fromHex(b.toHex()));
}
const texts = ['', ' ', 'AA', 'AA==', 'AA=', 'AA= =', 'AA = = ', 'A', 'AAA', 'AAA=', 'AAAA', 'AAAAA', 'AAAA=', 'AAAA==', 'AB==', 'AAB=', 'AB', 'AAB', '+/+/', '-_-_', '=', '==', 'A=', 'AA==A',
    'AAAAAA', 'AAAAAA==', 'AAAA AAA', 'A\tA\nA\fA\r', 'AA\v', 'AAAA*', 'é', 'AAAAAA==AAAA', 'AA===', 'AA= A', 'zzzzzzz'];
for (const s of texts) {
    for (const lastChunkHandling of ['loose', 'strict', 'stop-before-partial']) {
        t(() => Uint8Array.fromBase64(s, { lastChunkHandling }));
        for (const size of [0, 5]) {
            const into = new Uint8Array(size + 1).subarray(1);
            t(() => into.setFromBase64(s, { lastChunkHandling }));
            console.log(String(new Uint8Array(into.buffer)));
        }
    }
    t(() => Uint8Array.fromBase64(s, { alphabet: 'base64url' }));
}
for (const size of [1, 2, 3, 4, 5, 6, 7]) for (const s of ['AAECAwQF', 'AAEC AwQ=', 'AAECAwQ', 'AAEC', 'AA==']) {
    const into = new Uint8Array(size);
    t(() => into.setFromBase64(s));
    console.log(String(into));
}
for (const s of ['', '0', '00', '0aFf', '0g', '00zz11', 'ÿ0', ' 00', '0a0b0c0d']) {
    t(() => Uint8Array.fromHex(s));
    const into = new Uint8Array(3);
    t(() => into.setFromHex(s));
    console.log(String(into));
}
for (const o of [null, 1, 'x', {}, { alphabet: 'x' }, { alphabet: null }, { lastChunkHandling: 'no' }, { alphabet: new String('base64') }]) {
    t(() => Uint8Array.fromBase64('AAAA', o)); t(() => bytes.toBase64(o));
}
for (const v of [undefined, null, 5, {}, new String('AAAA')]) { t(() => Uint8Array.fromBase64(v)); t(() => Uint8Array.fromHex(v)); }
t(() => Uint8Array.prototype.toHex.call([1])); t(() => Uint8Array.prototype.toHex.call(new Uint8ClampedArray(1))); t(() => Uint8Array.prototype.toBase64.call(new Uint16Array(1)));
for (const n of ['fromBase64', 'fromHex']) console.log(n, Uint8Array[n].name, Uint8Array[n].length, Object.getOwnPropertyDescriptor(Uint8Array, n).enumerable, n in Uint16Array);
for (const n of ['toBase64', 'toHex', 'setFromBase64', 'setFromHex']) console.log(n, Uint8Array.prototype[n].name, Uint8Array.prototype[n].length, Object.getOwnPropertyDescriptor(Uint8Array.prototype, n).enumerable);

const m = new Map([['a', 1], [NaN, 2], [0, 3]]), k = {}, w = new WeakMap([[k, 'w']]);
for (const c of [Map, WeakMap]) for (const n of ['getOrInsert', 'getOrInsertComputed']) { const f = c.prototype[n]; console.log(n, f.name, f.length, Object.getOwnPropertyDescriptor(c.prototype, n).enumerable); }
t(() => [m.getOrInsert('a', 9), m.getOrInsert(NaN, 9), m.getOrInsert(-0, 9), m.getOrInsert('b', 9), m.getOrInsert('b', 10), m.getOrInsert('c'), m.size]);
t(() => [m.getOrInsertComputed('a', () => 9), m.getOrInsertComputed('d', (x) => x + x), m.getOrInsertComputed('d', () => { throw 1; })]);
t(() => m.getOrInsertComputed('e', () => { m.set('e', 'mine'); return 'given'; })); t(() => m.get('e'));
t(() => [...m.keys()].map(String)); t(() => m.getOrInsertComputed('a', 5)); t(() => m.getOrInsertComputed('q')); t(() => { m.getOrInsertComputed('r', () => { throw new RangeError; }); }); t(() => m.has('r'));
t(() => [w.getOrInsert(k, 1), w.getOrInsert(m, 2), w.get(m), w.getOrInsertComputed([], () => 3), w.getOrInsertComputed(k, () => 3)]);
t(() => w.getOrInsert(1, 1)); t(() => w.getOrInsertComputed('x', () => 1)); t(() => Map.prototype.getOrInsert.call(w, k, 1)); t(() => WeakMap.prototype.getOrInsert.call(m, k, 1)); t(() => Map.prototype.getOrInsertComputed.call({}, k, () => 1));
