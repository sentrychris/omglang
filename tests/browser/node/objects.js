// node objects.js SEED N: a script of N random things done to objects: properties of every kind, freezing, prototypes, Reflect, and proxies that log what they are asked and now and then lie. For run.sh
let s = +process.argv[2]; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const ri = n => Math.floor(r() * n), pick = a => a[ri(a.length)];
const list = (f, m) => { const a = []; for (let i = ri(m); i > 0; i--) a.push(f()); return a.join(', '); };
let list_of = 0;               // the object is an array of this many: no case makes holes, which arrays here have not
const key = del => { const k = any(); return !list_of || !/^\d$/.test(k) || !del && k < list_of ? k : '"x"'; };
const any = () => pick(['"a"', '"a"', '"b"', '"c"', '0', '1', '5', 'K', '"length"', '"name"', '"prototype"', '"g"', '"-0"', '"1.5"', '"x"']);
const val = () => pick(['1', '2', '"t"', 'undefined', 'null', '{ z: 1 }', '[3]', '-0', '0', 'NaN', '() => 7']);
const has = (k, f) => r() < .5 ? k + ': ' + f() + ', ' : '', bool = () => pick(['true', 'false']);
const desc = () => r() < .75 ? `{ ${has('value', val)}${has('writable', bool)}${has('enumerable', bool)}${has('configurable', bool)}}` : r() < .8 ? `{ get() { return ${val()}; }, ${has('enumerable', bool)}${has('configurable', bool)}${r() < .3 ? 'set(v) { L("set", v); }' : ''}}` : pick(['{}', '{ set(v) { this.w = v; } }', '{ get: 5 }', '{ get() {}, value: 1 }', '5', 'undefined', '{ get: undefined }']);
const base = () => pick(['{}', '{ a: 1, b: 2 }', '{ a: 1, get g() { return this.a; }, set g(v) { this.a = v; } }', '[1, 2, 3]', '[]', 'function f(a, b) { "use strict"; return [this === undefined, a, new.target === undefined]; }', 'class C { static a = 1; constructor(x) { this.x = x; } m() {} }', '(...a) => a.length', 'new Uint8Array([1, 2])', 'new String("ab")', '{ [K]: 1, 1: 2, a: { b: 1 }, 0: 3 }', 'Object.create({ a: 5, get c() { return this.b; }, set c(v) { this.b = v; } })', 'Object.create(null)', 'Object.create(proxied({ a: 1, c: 2 }, {}))', 'new (class A extends Array {})(1, 2, 3)', '/x/g', 'new Date(5)', 'new Map([[1, 2]])', 'f0.bind(null, 1)']);
const TRAPS = 'get set has deleteProperty ownKeys getPrototypeOf getOwnPropertyDescriptor isExtensible preventExtensions defineProperty setPrototypeOf apply construct'.split(' ');
const lies = { get: () => val(), set: bool, has: bool, deleteProperty: bool, ownKeys: () => `[${list(() => key().replace(/^\d$/, '"$&"'), 5)}]`, getPrototypeOf: () => pick(['null', 'Array.prototype', '5']), getOwnPropertyDescriptor: () => pick(['undefined', '{ value: 1 }', '5']), isExtensible: bool, preventExtensions: bool, defineProperty: () => 'true', setPrototypeOf: bool, apply: val, construct: () => pick(['{}', '5', '[1]']) };
const handler = () => { let t = ''; const how = ri(4); for (const n of TRAPS) if (how == 1 || how > 1 && r() < .3) t += r() < .85 ? `${n}: 1, ` : `${n}: () => (${lies[n]()}), `; return `{ ${t}}`; };
const make = () => { let o = base(); list_of = /^\[1|Array/.test(o) ? 3 : o == '[]' ? -1 : 0; for (let i = r() < .5 ? 1 : ri(3); i > 0; i--) o = `proxied(${o}, ${handler()})`; return o; };
const act = () => pick([
  () => `o[${key()}]`, () => `o[${key()}] = ${val()}`, () => `delete o[${key(1)}]`, () => `${key()} in o`, () => `Object.keys(o)`, () => `Reflect.ownKeys(o)`, () => `Object.defineProperty(o, ${key()}, ${desc()}) === o`, () => `Object.defineProperty(o, ${key()}, ${desc()}) === o`, () => `Reflect.defineProperty(o, ${key()}, ${desc()})`,
  () => `Object.getOwnPropertyDescriptor(o, ${key()})`, () => `Object.getOwnPropertyDescriptors(o)`, () => `Object.freeze(o) === o`, () => `Object.seal(o) === o`, () => `Object.preventExtensions(o) === o`, () => `[Object.isFrozen(o), Object.isSealed(o), Object.isExtensible(o)]`, () => `Object.getPrototypeOf(o) === Object.prototype`, () => `Object.setPrototypeOf(o, ${pick(['null', '{ c: 3 }', 'Object.prototype', 'o', 'Array.prototype'])}) === o`, () => `Reflect.setPrototypeOf(o, ${pick(['null', '{ c: 3 }', 'Object.prototype'])})`,
  () => `({ ...o })`, () => `Object.assign({}, o)`, () => `Object.assign(o, { a: 8, b: 9 }) === o`, () => `(() => { const k = []; for (const x in o) k.push(x); return k; })()`, () => `Object.entries(o)`, () => `Object.getOwnPropertyNames(o)`, () => `Object.getOwnPropertySymbols(o)`, () => `Reflect.set(o, ${key()}, ${val()})`, () => `(q => [Reflect.set(o, ${key()}, ${val()}, q), q])({})`, () => `Reflect.get(o, ${key()}, { a: 77, b: 78 })`, () => `Reflect.has(o, ${key()})`, () => `Reflect.deleteProperty(o, ${key(1)})`,
  () => `typeof o`, () => `Object.prototype.toString.call(o)`, () => `Array.isArray(o)`, () => `JSON.stringify(o)`, () => `o instanceof ${pick(['Object', 'Array', 'Function', 'o'])}`, () => `Object.hasOwn(o, ${key()})`, () => `Object.prototype.propertyIsEnumerable.call(o, ${key()})`, () => `(q => { q[${key()}] = ${val()}; return Object.keys(q); })(Object.create(o))`, () => `o(${list(val, 3)})`, () => `new o(${list(val, 3)})`, () => `Reflect.apply(o, ${val()}, [${list(val, 3)}])`, () => `Reflect.construct(o, [${list(val, 3)}], ${pick(['o', 'Array', 'f0', 'Math.max'])}) instanceof ${pick(['o', 'Array', 'f0'])}`, () => `[].concat(o).length`, () => `[...o]`, () => `o.length`, () => `o.name`, () => `(({ a, ...rest }) => [a, rest])(o)`, () => `o.${pick(['a', 'b', 'c', 'g'])}${pick(['++', ' += 2', ' ??= 4'])}`, () => `Object.prototype.isPrototypeOf.call(${pick(['Object.prototype', 'Array.prototype', 'o'])}, o)`, () => `o.push(${list(val, 3)})`, () => `o.pop()`, () => `o.length = ${pick(['0', list_of < 0 ? '0' : '1', '-1'])}`, () => `Object.fromEntries(Object.entries(o))`, () => `Function.prototype.bind.call(o, null, 1).length`, () => `o === o.valueOf()`, () => `(class X extends o {}, 0)`])();
console.log(`const K = Symbol("k"), LOG = [];
function f0() {}
const L = (...a) => { LOG.push(a.map(show).join(":")); };
function show(v, d = 0) {
  if (typeof v == "string") return JSON.stringify(v);
  if (typeof v == "symbol") return "K";
  if (typeof v == "function") return "fn";
  if (v === null || typeof v != "object") return Object.is(v, -0) ? "-0" : String(v);
  if (MADE.has(v)) return "o" + MADE.get(v);
  if (d > 3) return "...";
  const keys = Reflect.ownKeys(v).map(k => (typeof k == "string" ? k : "K") + (Object.prototype.propertyIsEnumerable.call(v, k) ? "" : "?") + "=" + show(Object.getOwnPropertyDescriptor(v, k).value, d + 1));
  return (Array.isArray(v) ? "A" : "") + "{" + keys.join(" ") + "}";
}
const MADE = new Map();
const under = [];
function proxied(o, h) {
  for (const k in h) if (h[k] === 1) h[k] = (...a) => { LOG.push(k + (typeof a[1] == "string" || typeof a[1] == "symbol" ? "." + String(a[1]) : "")); return Reflect[k](...a); };
  const p = new Proxy(o, h);
  under.push(o);
  MADE.set(p, MADE.size);
  return p;
}
function run(n, make, acts) {
  console.log("== " + n);
  let o;
  MADE.clear(); under.length = 0; LOG.length = 0;
  try { o = make(); } catch (e) { console.log("made", e.name); return; }
  for (const f of acts) {
    LOG.length = 0;
    let t;
    try { t = show(f(o)); } catch (e) { t = "throws " + e.name; }
    // what a proxy is asked, each once: how often and in which order is V8's own in places
    console.log(t, [...new Set(LOG)].filter(x => !/^(getOwn|isExt)/.test(x)).sort().join(" "));
  }
  LOG.length = 0;
  if (!under.length) { try { console.log("left", show(o)); } catch (e) { console.log("left", e.name); } }
  else if (!MADE.has(under[0])) try { console.log("under", show(under[0])); } catch (e) { console.log("under", e.name); }
}`);
for (let i = 0; i < N; i++) {
  const o = make(), acts = []; for (let j = 2 + ri(6); j > 0; j--) acts.push(`o => ${r() < .35 ? `{ "use strict"; return ${act()}; }` : act()}`);
  console.log(`run(${i}, () => (${o}), [${acts.join(',\n  ')}]);`);
}
