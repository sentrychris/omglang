'use strict'
// What a proxy of a function traps, the traps for prototypes and for what is fixed, and constructors.
const log = [], say = (...a) => console.log(...a.map(x => typeof x === 'function' ? 'function' : typeof x === 'object' && x ? JSON.stringify(x) : String(x)))
const all = {}
for (const n of ['get','set','has','deleteProperty','ownKeys','getOwnPropertyDescriptor','defineProperty','getPrototypeOf','setPrototypeOf','isExtensible','preventExtensions','apply','construct'])
  all[n] = (...a) => { log.push(n + (typeof a[1] === 'string' ? ':' + a[1] : typeof a[1] === 'symbol' ? ':' + a[1].toString() : '')); return Reflect[n](...(n === 'set' ? a.slice(0, 3) : a)) }
const told = () => { console.log(log.sort().join(' ')); log.length = 0 }
function f(a, b) { return a + b }
f.x = 1
const p = new Proxy(f, all)
say(p.x, p.length, p.name, p.y); told()
p.y = 2; say(f.y); told()
say('x' in p, 'zz' in p, Object.hasOwn(p, 'x'), p.hasOwnProperty('q')); told()
say(delete p.x, f.x); told()
say(Object.keys(p)); told()
say(Object.getOwnPropertyNames(p).sort()); told()
say(p(1, 2), typeof p, p instanceof Function); told()
say(p.call(null, 3, 4), p.apply(null, [5, 6])); told()
say(typeof new p(1, 2)); told()
say(Object.getPrototypeOf(p) === Function.prototype, p.__proto__ === Function.prototype); told()
say(Object.getOwnPropertyDescriptor(p, 'y')); told()
Object.defineProperty(p, 'z', { value: 5, enumerable: false }); say(f.z); told()
for (const k in p) say(k); told()
say(Object.isExtensible(p), Object.isFrozen(p)); told()
Object.preventExtensions(p); say(Object.isExtensible(f), Object.isExtensible(p)); told()
// objects
class A { hi() { return 'hi' } }
const o = new Proxy({ a: 1 }, { getPrototypeOf() { return A.prototype } })
say(o instanceof A, A.prototype.isPrototypeOf(o), Object.getPrototypeOf(o) === A.prototype, o.hi)
const q = new Proxy({}, { ownKeys() { return ['a', 'b', Symbol.iterator] }, getOwnPropertyDescriptor(t, k) { return { value: 1, enumerable: k !== 'b', configurable: true } } })
say(Object.keys(q), Object.getOwnPropertyNames(q), Object.getOwnPropertySymbols(q).length, Reflect.ownKeys(q).length)
say(Object.keys(new Proxy({}, { ownKeys() { return ['a', 'b'] } })))
say(Object.keys(new Proxy({ a: 1, c: 2 }, { ownKeys() { return ['a', 'b'] } })))
say(Object.keys(new Proxy([1, 2], {})), Object.keys(new Proxy(function () {}, {})), Object.getOwnPropertyNames(new Proxy([1], {})))
const st = new Proxy({}, { setPrototypeOf() { return false } })
try { Object.setPrototypeOf(st, null) } catch (e) { say(e.name) }
say(Reflect.setPrototypeOf(st, null), Reflect.setPrototypeOf({}, null))
const late = {}; const lp = new Proxy(late, {}); Object.setPrototypeOf(late, A.prototype)
say(lp instanceof A, lp.hi())
Object.setPrototypeOf(lp, null); say(Object.getPrototypeOf(late))
const fz = new Proxy({ a: 1 }, {}); Object.freeze(fz); Reflect.set(fz, 'a', 2); say(fz.a, Object.isFrozen(fz), Object.isSealed(fz))
class B { static s = 7; constructor(v) { this.v = v } get w() { return this.v * 2 } }
const PB = new Proxy(B, { construct(t, a, nt) { const r = Reflect.construct(t, a, nt); r.tag = 1; return r } })
const b = new PB(4); say(PB.s, b.w, b.tag, b instanceof B, b instanceof PB, PB.prototype === B.prototype)
class C extends PB { constructor() { super(5) } }
const c = new C(); say(c.v, c.tag, c instanceof C, C.s)
const jq = new Proxy(Object.assign(function () { return 'called' }, { fn: { v: 1 }, ajax() { return 'ajax' } }), { get(t, k, r) { return k in t ? t[k] : 'none:' + String(k) } })
say(jq(), jq.fn, jq.ajax(), jq.other)
const { proxy, revoke } = Proxy.revocable(function () {}, {}); revoke()
for (const g of [() => proxy.x, () => proxy(), () => { proxy.x = 1 }, () => Object.keys(proxy)]) try { g() } catch (e) { say(e.name) }
// constructors
function t(name, f) { var r; try { r = f(); r = typeof r == "object" || typeof r == "function" ? typeof r : String(r); } catch (e) { r = e.name + ": " + e.message; } console.log(name + ": " + r); }
t("1", function () { return Reflect.construct(Array, [1], 5); });
t("2", function () { return Reflect.construct(Array, [1], {}); });
t("3", function () { return Reflect.construct(5, [1]); });
t("4", function () { return Reflect.construct(Array, [1], undefined); });
t("8", function () { return Reflect.construct(Object, [{a: 1}], Array).a; });
t("9", function () { var o = {}; return Reflect.construct(Object, [o], Array) === o; });
t("10", function () { class A extends Object { constructor(x) { super(x); } } var o = {}; return new A(o) === o; });
t("11", function () { return new Object(Object.prototype) === Object.prototype; });
t("12", function () { return Reflect.construct(Date, [0], Array) instanceof Array; });
t("13", function () { return Reflect.construct(new Proxy(function () {}, {construct: function () { return 1; }}), []); });
t("16", function () { var nt, F = function () { nt = new.target; }, P = new Proxy(F, {}); new P(); return nt === F || nt === P ? (nt === P ? "proxy" : "target") : "other"; });
t("17", function () { var got, P = new Proxy(function () {}, {construct: function (t, a, n) { got = n; return {}; }}); new P(); return got === P; });
t("18", function () { class A extends new Proxy(class { constructor() { this.t = new.target.name; } }, {}) {} return new A().t; });
t("19", function () { var P = new Proxy(function F() {}, {get: function (t, k) { return k == "prototype" ? Array.prototype : t[k]; }}); return new P() instanceof Array; });
