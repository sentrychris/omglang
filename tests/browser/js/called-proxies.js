// Proxies of functions and classes: every trap is asked, and a chain of
// proxies without an end is an error and no loop.
const t = (n, f) => { try { const r = f(); console.log(n, typeof r == 'object' ? JSON.stringify(r) : String(r)); } catch (e) { console.log(n, e.name); } };
const mk = (path) => new Proxy(function () { }, { get: (o, k) => mk([...path, String(k)]), apply: (o, th, a) => path.join('.') + '(' + a + ')' });
t(1, () => mk([]).a.b.c(1, 2));
t(2, () => { const log = []; const p = new Proxy(class A { static x = 1; m() { return 2 } }, { get(o, k, r) { log.push('get ' + String(k)); return Reflect.get(o, k, r) }, set(o, k, v, r) { log.push('set ' + k); return Reflect.set(o, k, v, r) }, has(o, k) { log.push('has ' + k); return k in o }, deleteProperty(o, k) { log.push('del ' + k); return delete o[k] }, construct(o, a, n) { log.push('new'); return Reflect.construct(o, a, n) }, ownKeys(o) { log.push('keys'); return Reflect.ownKeys(o) }, getPrototypeOf(o) { log.push('proto'); return Reflect.getPrototypeOf(o) }, defineProperty(o, k, d) { log.push('def ' + k); return Reflect.defineProperty(o, k, d) }, getOwnPropertyDescriptor(o, k) { log.push('desc ' + String(k)); return Reflect.getOwnPropertyDescriptor(o, k) } });
  const out = [p.x, new p().m(), 'x' in p, (p.y = 5, p.y), delete p.y, Reflect.ownKeys(p), Object.keys(p), typeof p, p.name, new p instanceof p, Object.getPrototypeOf(p) === Function.prototype, p.hasOwnProperty('x')]; return [out, log]; });
t(3, () => { const f = () => 1; f.z = 3; const p = new Proxy(f, {}); p.w = 1; return [p.z, f.w, p.length, p.name, p(), Object.keys(p)]; });
t(4, () => { class B { static s = 4 } class C extends (new Proxy(B, { get: (o, k, r) => k == 's' ? 9 : Reflect.get(o, k, r) })) { } return [C.s, new C instanceof B]; });
t(5, () => { const p = new Proxy(() => 1, {}); new p; });
t(6, () => { const { proxy, revoke } = Proxy.revocable(() => 1, {}); revoke(); return typeof proxy + proxy.x; });
t(7, () => { const p = new Proxy(function f() { }, { get: (o, k) => k == 'then' ? undefined : 7 }); return [p.foo, p.call, p.then]; });
t(8, () => String(new Proxy(function f() { }, {})));
t(9, () => Object.prototype.toString.call(new Proxy(function f() { }, {})));
t(10, () => { const p = new Proxy(function f() { }, {}); return p === p.valueOf(); });
t(11, () => new Proxy(function (...a) { return this }, {}).call(5) == 5);
t(12, () => new Proxy(function (...a) { return a.length }, {}).apply(5, [1, 2]));
t(13, () => new Proxy(function (...a) { return a.length }, {}).bind(5, 1)(4));
t(14, () => { const f = function () { return new.target === p }; const p = new Proxy(f, {}); function g() { this.x = new.target === q } const q = new Proxy(g, {}); return [p(), new q().x]; });
t(15, () => { const p = new Proxy(function () { }, { construct() { return 1 } }); new p; });
t(16, () => { const p = new Proxy(class { }, {}); p(); });
t(17, () => { const p = new Proxy({}, { apply() { return 1 } }); p(); });
const loop = () => { const p = new Proxy({}, {}); Object.setPrototypeOf(p, p); return p; };
t(101, () => loop().x); t(102, () => { loop().x = 1; }); t(103, () => 'x' in loop()); t(104, () => loop() instanceof Array); t(105, () => { for (const k in loop()); }); t(106, () => Array.prototype.isPrototypeOf(loop()));
t(107, () => { const o = {}; const p = new Proxy({}, {}); Object.setPrototypeOf(o, p); Object.setPrototypeOf(p, o); return o.zz; });
t(109, () => { let p = {}; for (let i = 0; i < 100000; i++) p = Object.create(p); return p.x; });
t(110, () => { const p = new Proxy({}, { get(t, k, r) { return r[k]; } }); return p.x; });
t(111, () => { let p = () => 1; for (let i = 0; i < 20000; i++) p = p.bind(); return p(); });
t(112, () => { let p = () => 1; for (let i = 0; i < 20000; i++) p = new Proxy(p, {}); return p(); });
