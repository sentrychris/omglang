// BigInt: numbers without an end. What is long is shown as a number made of its letters.
function hash(s) { let h = 7; for (let i = 0; i < s.length; i++) h = Math.imul(h, 31) + s.charCodeAt(i) | 0; return (h >>> 0).toString(16); }
function tries(f) { try { const v = f(); return typeof v == 'bigint' ? v + 'n' : String(v); } catch (e) { return e.name; } }
function all(name, ...fs) { console.log(name + ': ' + fs.map(tries).join(' ')); }

// --- how they are written ---
console.log(1n, -5n, [1n, [2n]], { a: 3n }, 0xffn, 0B101n, 0o17n, 1_000_000n, 0n, -0n, Object(6n));
console.log(String(0xFFFF_FFFF_FFFF_FFFF_FFFFn), `${2n ** 64n}`, typeof 1n, typeof Object(1n), (12345678901234567890n).toString(36));
all('not a number', ...['1.5n', '01n', '1e3n', '08n', '0xn', '1_n', '1n1', '3in [1]', '-2n ** 2n', '1n = 2', '2n++', '.5n', '0b2n'].map(t => () => eval(t)));
all('keys', () => Object.keys({ 10n: 1, 0x10n: 2, 3n: 4 }), () => ['a', 'b', 'c'][1n], () => ({ 5: 'five' })[5n], () => 1n in ['x', 'y'],
  () => { class A { static 7n = 8; static 9n() { return 1; } } return A[7] + A[9n](); }, () => { const { 2n: x } = [1, 2, 3]; return x; });

// --- operators ---
all('sums', () => 1n + 2n, () => 1n - 2n, () => 3n * -4n, () => 7n / 2n, () => -7n / 2n, () => 7n % -2n, () => -7n % 2n, () => 2n ** 10n, () => (-2n) ** 3n, () => 0n ** 0n, () => 5n ** 0n);
all('bits', () => 6n & 3n, () => -6n & 3n, () => 6n | -3n, () => -6n ^ 3n, () => ~5n, () => ~-1n, () => 1n << 70n, () => -5n >> 1n, () => -5n >> 100n, () => 5n >> 100n, () => 1n << -1n, () => 4n >> -2n, () => 0n << 2n ** 90n, () => -1n >> 2n ** 90n, () => 1n >> 2n ** 90n);
all('refused', () => 1n + 1, () => 1 - 1n, () => 2n * 1.5, () => 1n / 0n, () => 1n % 0n, () => 2n ** -1n, () => 1n >>> 0n, () => 1n >>> 0, () => 1n & 1, () => 1 << 1n, () => ~{} + 1n, () => +1n, () => 1n << 2n ** 90n, () => 2n ** 2n ** 90n, () => 1n * undefined, () => null - 1n, () => true + 1n, () => 1n * Symbol());
all('with others', () => 1n + 'a', () => 'a' + 1n, () => 1n + [2], () => 1n + {}, () => -(-3n), () => -Object(3n), () => Object(3n) * 2n, () => ({ valueOf() { return 4n; } }) ** 2n, () => !0n, () => !1n, () => 0n || 'or', () => 1n && 'and', () => 0n ?? 'no', () => (0n ? 1 : 2), () => typeof -Object(1n), () => void 1n);
all('counted', () => { let x = 1n; return [x++, x, ++x, x--, --x, x]; }, () => { const o = { a: 9223372036854775807n }; o.a++; return [o.a, o.a++ + ++o.a, o['a'] -= 5n]; }, () => { const a = [4611686018427387903n]; a[0]++; a[0] *= a[0]; return a; },
  () => { let x = 5n; x += 3n; x *= x; x -= 1n; x /= 2n; x %= 20n; x **= 2n; x <<= 65n; x >>= 60n; x |= 3n; x &= 0xfffn; x ^= -1n; return x; }, () => { let x = 1n; x += 1; return x; }, () => { let x = 1n; x >>>= 1n; return x; }, () => { let x = 0n; x ||= 7n; x &&= 8n; x ??= 9n; return x; }, () => { let x = '3'; x++; return x; }, () => { let x = { valueOf: () => 3n }; return [x++, x]; });
let t = 1n; for (let i = 1n; i <= 30n; i++) t *= i; console.log('30!', String(t));
let fib = [0n, 1n]; for (let i = 0; i < 400; i++) fib = [fib[1], fib[0] + fib[1]]; console.log(String(fib[0]));

// --- compared with everything, by six operators at once ---
const others = [0n, 1n, -1n, 2n ** 53n, 2n ** 53n + 1n, 2n ** 64n, -(2n ** 64n), 10n ** 400n, -(10n ** 400n), 0, -0, 1, 1.5, -1, 2 ** 53, 2 ** 64, -(2 ** 64), 1.7976931348623157e308, NaN, Infinity, -Infinity,
  '', '1', ' 1 ', '1n', '1.0', '0x1', 'x', '18446744073709551616', '9007199254740993', true, false, null, undefined, [], [1n], {}, Object(1n), { valueOf: () => 1n }, Symbol.iterator, x => x];
for (const a of others) if (typeof a == 'bigint') {
  let line = '';
  for (const b of others) line += tries(() => { let n = 0; for (const x of [a == b, a === b, b == a]) n = n * 2 + (x ? 1 : 0); return n; }) + tries(() => { let n = 0; for (const x of [a < b, a <= b, a > b, a >= b, b < a, b <= a]) n = n * 2 + (x ? 1 : 0); return n; }) + ' ';
  console.log(line.replace(/TypeError/g, 'T'));
}
all('the same', () => Object.is(1n, 1n), () => Object.is(1n, 1), () => Object.is(0n, -0n), () => [1n, 2n].indexOf(2n), () => [1n].includes(1), () => [2n ** 100n].includes(2n ** 100n), () => new Set([1n, 1, '1', 1n, 2n ** 80n, 2n ** 80n, 10n, -10n]).size,
  () => new Map([[1n, 'a'], [1, 'b'], ['1', 'c'], [2n ** 80n, 'd']]).get(1n), () => new Map([[2n ** 80n, 'd']]).get(2n ** 80n), () => new Map([[1n, 'a']]).has(1), () => { switch (3n) { case 3: return 'number'; case '3': return 'string'; case 3n: return 'big'; } }, () => new WeakSet().add(1n));
all('in order', () => [3n, 1, 2n, -5n, 1.5, 10n].sort((a, b) => a < b ? -1 : a > b ? 1 : 0), () => [10n, 9n, 1n].sort(), () => new BigInt64Array([5n, -1n, 3n]).sort(), () => new BigUint64Array([5n, -1n, 3n]).sort(), () => new BigInt64Array([5n, -1n, 3n]).sort((a, b) => Number(b - a)));

// --- made of others and made into others ---
const from = ['', ' 12 ', '-12', '+12', '- 12', '0x1F', '-0x1F', '0b101', '0o17', '0x', '1e3', '1.0', '12n', '1_000', '\u00a0\n7\ufeff', 'Infinity', '00012', '-0', '9'.repeat(40), 0, -0, 1.5, 1e21, 2 ** 70, -(2 ** 53), 5e-324, 1.7976931348623157e308, NaN, Infinity, true, false, null, undefined, [], [5], ['7', 8], {}, { valueOf: () => 3 }, { valueOf: () => 1.5 }, { toString: () => '44' }, Object(9n), new Date(5), Symbol()];
all('BigInt()', () => BigInt(), ...from.map(v => () => { const s = String(BigInt(v)); return s.length > 60 ? hash(s) : s; }), () => new BigInt(1), () => BigInt.length + BigInt.name);
all('Number()', () => Number(5n), () => Number(2n ** 53n + 1n), () => Number(2n ** 53n + 3n), () => Number(2n ** 1024n), () => Number(-(2n ** 1024n) + 1n), () => Number(2n ** 1024n - 2n ** 970n), () => Number(2n ** 1024n - 2n ** 970n - 1n), () => Number(-0n), () => Number(Object(7n)), () => new Number(8n) + 1, () => parseInt('12n'), () => parseInt(2n ** 70n), () => parseFloat(5n), () => isNaN(1n), () => Number.isInteger(1n), () => Number.isSafeInteger(1n), () => isFinite(1n));
all('String()', () => String(5n), () => 5n + '', () => [1n, 2n].join('-'), () => `${-7n}`, () => (255n).toString(16), () => (-255n).toString(2), () => (255n).toString(37), () => (255n).toString(1), () => (1n).toString(null), () => (12n).toString(undefined), () => (5n).valueOf(), () => BigInt.prototype.valueOf.call(Object(5n)), () => BigInt.prototype.toString.call(5), () => BigInt.prototype.valueOf.call({}), () => 'abc'.charAt(1n), () => 'ab'.repeat(2n), () => 'x'.concat(1n), () => 'a1b'.split(1n), () => 'a1b'.replace(1n, 2n));
all('refused by', () => Math.abs(1n), () => Math.max(1, 2n), () => Math.max(NaN, 2n), () => Math.floor(1n), () => isNaN(1n), () => new Date(1n), () => [1, 2].at(1n), () => 'abc'.slice(1n), () => new Array(3n).length, () => new Uint8Array(3n), () => new Uint8Array([3n]), () => new BigInt64Array([3]), () => String.fromCharCode(65n), () => (1.5).toFixed(1n));
all('JSON', () => JSON.stringify(1n), () => JSON.stringify({ a: [1n] }), () => JSON.stringify(Object(1n)), () => JSON.stringify({ a: 1n }, (k, v) => typeof v == 'bigint' ? v + 'n' : v), () => { BigInt.prototype.toJSON = function () { 'use strict'; return typeof this + this; }; const s = JSON.stringify({ a: 2n, b: Object(3n) }); delete BigInt.prototype.toJSON; return s; }, () => JSON.stringify({ [5n]: 1 }));
all('objects', () => Object(1n) === Object(1n), () => Object(1n) == 1n, () => Object(1n) instanceof BigInt, () => 1n instanceof BigInt, () => Object.prototype.toString.call(1n), () => BigInt.prototype[Symbol.toStringTag], () => (1n).constructor === BigInt, () => { BigInt.prototype.twice = function () { return this * 2n; }; const r = (21n).twice(); delete BigInt.prototype.twice; return r; }, () => { 'use strict'; (1n).x = 1; }, () => (1n).x, () => Object.keys(1n).length, () => Object.getOwnPropertyNames(BigInt).join(), () => Object.getOwnPropertyNames(BigInt.prototype).join(), () => [...1n], () => 'a' in 1n, () => (1n)(), () => Array.from(3n).length, () => Object.assign({}, 1n), () => { const { x } = 1n; return x; });
all('a boxed one is no decoder', () => Object(1n) + 1n, () => new TextDecoder() + 1n, () => BigInt.prototype.toString.call(new TextDecoder()), () => new TextDecoder().decode.call(Object(1n)));

// --- cut to a number of bits, and kept in bytes ---
for (const v of [0n, 1n, -1n, 127n, 128n, -128n, -129n, 2n ** 63n, -(2n ** 63n) - 1n, 2n ** 64n - 1n, 2n ** 64n, 2n ** 200n + 5n, -(2n ** 200n) - 5n]) all('cut', ...[0, 1, 8, 28, 62, 63, 64, 65, 200].flatMap(n => [() => BigInt.asIntN(n, v), () => BigInt.asUintN(n, v)]));
all('cut wrongly', () => BigInt.asIntN(-1, 1n), () => BigInt.asIntN(2 ** 53, 1n), () => BigInt.asIntN(2 ** 53 - 1, -5n), () => BigInt.asUintN(8, 1), () => BigInt.asUintN('8', '257'), () => BigInt.asUintN(8), () => BigInt.asIntN(1n, 1n), () => BigInt.asUintN(8.9, true), () => BigInt.asIntN());
const buffer = new ArrayBuffer(24), signed = new BigInt64Array(buffer), plain = new BigUint64Array(buffer), bytes = new Uint8Array(buffer), view = new DataView(buffer);
signed[0] = -2n; plain[1] = 2n ** 64n + 258n; signed[2] = 2n ** 63n; console.log(signed.join(), plain.join(), bytes.join());
view.setBigInt64(1, -3n); view.setBigUint64(9, 2n ** 63n + 1n, true); console.log(bytes.join(), String([view.getBigInt64(1), view.getBigUint64(1), view.getBigInt64(9, true), view.getBigUint64(9, true), view.getBigInt64(9), view.getBigUint64(9)]));
all('bytes', () => signed[0] = 5, () => signed[0] = '12', () => signed[0], () => signed[0] = 'x', () => signed[9] = 1, () => signed.fill(7n), () => signed.fill(7), () => signed.indexOf(7n), () => signed.indexOf(7), () => signed.includes(7n), () => signed.map(x => x * 2n), () => signed.map(Number), () => signed.with(0, 1n), () => signed.set([1n, 2n], 1), () => signed.set([1]), () => signed.set(new Uint8Array(1)), () => signed.set(new BigUint64Array([2n ** 64n - 1n])), () => signed, () => new BigInt64Array(new Uint8Array(1)), () => new Uint8Array(new BigInt64Array(1)), () => new BigInt64Array(2), () => BigInt64Array.from([1n, '2', true]), () => BigInt64Array.of(1n), () => BigInt64Array.of(1), () => BigInt64Array.BYTES_PER_ELEMENT, () => view.setBigInt64(0, 1), () => view.getBigInt64(17), () => view.getBigInt64(-1), () => new BigInt64Array(new ArrayBuffer(12)), () => Object.prototype.toString.call(plain), () => signed.reduce((a, b) => a + b), () => signed.toSorted(), () => signed.at(-1), () => signed.toReversed(), () => signed.fill(7, 3), () => { new Uint8Array(1)[5] = 1n; }, () => signed.set([1], 9), () => signed.set(new Uint8Array(9)), () => new Float64Array([NaN, 3, 0, -0, 1, NaN, -Infinity]).sort().map(x => 1 / x));

// --- numbers made up at random: the sums of forty in one hash ---
let seed = 5;
function r(n) { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return Math.floor(((t ^ t >>> 14) >>> 0) / 4294967296 * n); }
function big(most) {
  // digits that are all F or 0 but for a few are where a carry goes a long way
  let hex = '0x0'; const kind = r(5);
  for (let i = r(most); i > 0; i -= 4) hex += kind == 0 ? 'f' : kind == 1 ? (r(30) ? '0' : '1') : kind == 2 ? (r(30) ? 'f' : 'e') : r(16).toString(16);
  return r(2) ? BigInt(hex) : -BigInt(hex);
}
const ops = { '+': (a, b) => a + b, '-': (a, b) => a - b, '*': (a, b) => a * b, '/': (a, b) => a / b, '%': (a, b) => a % b, '&': (a, b) => a & b, '|': (a, b) => a | b, '^': (a, b) => a ^ b, '<<': (a, b) => a << (b & 255n), '>>': (a, b) => a >> (b & 255n), '**': (a, b) => a ** (b & 7n),
  'square': a => a * a, 'text': a => [a.toString(2 + r(35)), a], 'read': a => BigInt(String(a)) == a && BigInt('0x' + (a < 0n ? -a : a).toString(16)), 'number': (a, b) => [Number(a), Number(a) == a, a < Number(b), BigInt(Math.floor(Number(b % 2n ** 1000n)))], 'cut': (a, b) => [BigInt.asIntN(Number(b & 511n), a), BigInt.asUintN(Number(b & 511n), a)] };
for (const most of [70, 140, 700, 4000]) for (const op in ops) {
  const parts = [];
  for (let i = 0; i < 40; i++) { const a = big(most), b = big(r(3) ? most : most / 2); parts.push(tries(() => ops[op](a, b))); }
  console.log(most, op, hash(parts.join()));
}
// a division whose first guess at a digit is one too large, even after it has been looked at
console.log(String([(2n ** 84n - 2n ** 28n) / (2n ** 56n - 1n), (2n ** 111n) / (2n ** 83n + 1n), (2n ** 112n - 1n) % (2n ** 83n + 2n ** 28n - 1n), ((1n << 167n) + 3n) / ((1n << 139n) + (1n << 55n) + 7n)]));
// around the largest whole numbers of a processor
console.log(String([3037000500n * 3037000500n, 3037000499n * -3037000500n, 2n ** 31n * 2n ** 32n, -(2n ** 31n) * 2n ** 32n, 4611686018427387904n + 4611686018427387904n, -4611686018427387904n - 4611686018427387905n, 4611686018427387903n + 1n, -(2n ** 63n) / -1n, 2n ** 62n - 1n]));
// zeros in the middle of a long text
console.log(hash(String(10n ** 3000n + 7n)), hash((36n ** 2000n + 36n ** 900n).toString(36)), hash((7n ** 5000n + 1n).toString(7)), BigInt('1' + '0'.repeat(3000) + '5') - 10n ** 3001n);
// large ones, which are multiplied, divided and written another way
const wide = big(60000) * 2n + 1n, wider = big(150000) ** 2n + 77n;
console.log(hash(String(wide * wider)), (wide * wider) / wide == wider, (wide * wider + 5n) % wider == 5n, hash((wider / wide).toString(7)), BigInt(String(wider)) == wider, hash(String(wider % wide)), hash((3n ** 50000n).toString()));

// numbers in other bases, which are not always exact
for (const v of [0.1, 1 / 3, 255.5, 1e21, 1.7976931348623157e308, 123456789.123, 2 ** 70 + 2 ** 20, 5e-7, -0.75]) console.log(v, hash(Array.from({ length: 35 }, (_, i) => v.toString(i + 2)).join()));
for (const s of ['123456789012345678901234567890', 'ffffffffffffffffffffffffffffffffffffff', '101010101010101010101010101010101010101010101010101010101010101011111', 'zzzzzzzzzzzzzzzzzzzzzzzzzzz']) console.log(hash(Array.from({ length: 35 }, (_, i) => parseInt(s, i + 2)).join()));
// and 0 below 0
let below = -0; console.log([below % 5, below % 2 ** 70, -5 % 5, Math.floor(below), Math.ceil(-0.5), Math.round(-0.2), Math.trunc(-0.7), Math.trunc(0.7), Math.max(below, 0), Math.min(0, below), Math.max(below, below), Number(-0n)].map(x => Object.is(x, -0) ? '-0' : String(x)).join());
