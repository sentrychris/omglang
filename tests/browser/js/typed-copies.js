// Filling and copying typed arrays: every kind, every place, and overlaps
const KINDS = [Int8Array, Uint8Array, Uint8ClampedArray, Int16Array, Uint16Array, Int32Array, Uint32Array, Float32Array, Float64Array];
const show = a => a.constructor.name + "[" + Array.from(a).join() + "]";
const VALUES = [0, 1, -1, 255, 256, 300.7, -300.2, 1e10, NaN, Infinity, "7", null, undefined, true];
for (const K of KINDS) {
    for (const v of VALUES) console.log(String(v), show(new K(5).fill(v)));
    for (const [from, to] of [[1], [1, 3], [-2], [-3, -1], [3, 1], [0, 99], [99], [-99, 2], [null, 2], [NaN, "3"], [1.9, 3.9]])
        console.log(from, to, show(new K(5).fill(9, from, to)));
    for (const where of [[0, 2], [2, 0], [1, 3, 5], [-3, 0, -2], [0, -2], [5, 0], [3, 1, 99], [1, 1], [0, 4, 2]])
        console.log(where.join(), show(new K([1, 2, 3, 4, 5, 6, 7]).copyWithin(...where)));
}
// from one kind to another
for (const A of KINDS) for (const B of KINDS) {
    const a = new A([0, 1, -1, 127, 128, 200, 255, 256, -129, 65535, 65536, 1.5, -2.5]);
    const b = new B(15);
    b.set(a, 1);
    console.log(show(b), show(new B(a)));
}
// a part of a buffer, and what is around it stays
const all = new Uint8Array(16).fill(1);
const part = new Uint16Array(all.buffer, 4, 4);
part.fill(0x1234, 1, 3);
console.log(show(all));
part.copyWithin(0, 1);
console.log(show(all));
// into itself, both ways
const own = new Uint8Array([1, 2, 3, 4, 5, 6, 7, 8]);
own.set(own.subarray(0, 5), 2);
console.log(show(own));
own.set(own.subarray(3), 0);
console.log(show(own));
own.set(new Int8Array(own.buffer, 1, 3), 5);
console.log(show(own));
// a new one has bytes of its own
const copy = new Uint8Array(own);
copy[0] = 99;
console.log(own[0], copy[0], copy.buffer === own.buffer, copy.buffer.byteLength, new Uint8Array(own.subarray(2, 4)).buffer.byteLength);
// mistakes
for (const f of [() => own.set([1, 2], 7), () => own.set(copy, 1), () => own.set(copy, -1), () => own.set(new Float32Array(9)), () => Uint8Array.prototype.fill.call([], 1),
                 () => Uint8Array.prototype.copyWithin.call({}, 1), () => own.fill(Symbol())]) {
    try { f(); console.log("no error") } catch (e) { console.log(e.name) }
}
// the value is asked for once, before the places
const log = [];
const say = (name, v) => ({valueOf() { log.push(name); return v }});
console.log(show(new Uint8Array(4).fill(say("value", 3), say("from", 1), say("to", 3))), log.join());
// the buffer goes away meanwhile
for (const f of [(a, by) => a.fill(by), (a, by) => a.fill(1, by), (a, by) => a.copyWithin(0, by), (a, by) => a.set(new Uint8Array(1), by)]) {
    const gone = new Uint8Array(4);
    try { f(gone, {valueOf() { gone.buffer.transfer(); return 1 }}); console.log("no error") } catch (e) { console.log(e.name, gone.length) }
}
console.log(Object.getOwnPropertyNames(Object.getPrototypeOf(Uint8Array.prototype)).filter(n => n == "fill" || n == "copyWithin").sort().join(), Uint8Array.prototype.fill.length, Uint8Array.prototype.copyWithin.length, Uint8Array.prototype.fill === Array.prototype.fill);
// large ones take no time
const big = new Uint8Array(50_000_000).fill(7);
const other = new Uint8Array(50_000_000);
other.set(big);
console.log(big[49_999_999], other[49_999_999], new Uint8Array(big).copyWithin(1, 0)[25_000_000]);
