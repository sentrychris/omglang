const out = [];
const seen = new Set();
function walk(o, name) {
  if (o == null || (typeof o != 'object' && typeof o != 'function') || seen.has(o)) return; seen.add(o);
  for (const k of Reflect.ownKeys(o)) {
    const n = name + '.' + String(k); let d = Object.getOwnPropertyDescriptor(o, k);
    if (!d) { out.push(n + ' no descriptor'); continue; }
    let t = 'value' in d ? typeof d.value + (typeof d.value == 'function' ? d.value.length : '') : 'accessor' + (d.get ? 'g' : '') + (d.set ? 's' : '');
    out.push(n + ' ' + t + ' ' + (d.writable ? 'w' : '') + (d.enumerable ? 'e' : '') + (d.configurable ? 'c' : ''));
    if ('value' in d) walk(d.value, n);
  }
}
const G = 'Object Function Array String Number Boolean Symbol Math JSON Reflect Proxy Promise Map Set WeakMap WeakSet WeakRef FinalizationRegistry Date RegExp Error TypeError RangeError SyntaxError ReferenceError EvalError URIError AggregateError ArrayBuffer SharedArrayBuffer Atomics DataView Int8Array Uint8Array Uint8ClampedArray Int16Array Uint16Array Int32Array Uint32Array Float32Array Float64Array BigInt64Array BigUint64Array BigInt Iterator Intl parseInt parseFloat isNaN isFinite encodeURI encodeURIComponent decodeURI decodeURIComponent escape unescape globalThis NaN Infinity undefined eval queueMicrotask structuredClone'.split(' ');
for (const g of G) { if (!(g in globalThis)) { out.push(g + ' MISSING'); continue; } const v = globalThis[g]; out.push(g + ' ' + typeof v); if (g != 'globalThis' && g != 'Intl') walk(v, g); }
console.log(out.sort().join('\n'));
const gen = function* () { }, ag = async function* () { }, af = async () => { };
seen.clear(); out.length = 0;
walk(Object.getPrototypeOf(gen), 'Gen'); walk(Object.getPrototypeOf(gen.prototype), 'GenP'); walk(Object.getPrototypeOf([][Symbol.iterator]()), 'ArrIt'); walk(Object.getPrototypeOf(''[Symbol.iterator]()), 'StrIt'); walk(Object.getPrototypeOf(af), 'Async'); walk(Object.getPrototypeOf(Int8Array), 'TA');
console.log(out.sort().join('\n'));
