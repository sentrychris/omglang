const T = (n, f) => { const b = Date.now(); f(); console.log(n, Date.now() - b); };
class P { constructor(x) { this.x = x; this.y = 1; } get z() { return this.x; } add(o) { return new P(this.x + o.x); } static make(x) { return new P(x); } }
class Q extends P { constructor(x) { super(x); this.w = 2; } add(o) { return super.add(o); } }
T('new+method', () => { let p = new P(0), q = new P(1); for (let i = 0; i < 300000; i++) p = p.add(q); });
T('subclass', () => { let p = new Q(0), q = new P(1); for (let i = 0; i < 150000; i++) p.add(q); });
T('static', () => { for (let i = 0; i < 300000; i++) P.make(i); });
T('put', () => { const o = {}; for (let i = 0; i < 600000; i++) o['k' + i % 50] = i; });
T('put array', () => { const a = []; for (let i = 0; i < 600000; i++) a[i % 1000] = i; });
T('typed', () => { const a = new Uint8Array(1000); for (let i = 0; i < 600000; i++) a[i % 1000] = i; });
T('sort', () => { for (let k = 0; k < 20; k++) { const a = []; for (let i = 0; i < 3000; i++) a.push((i * 7919) % 3001); a.sort((x, y) => x - y); } });
T('sort text', () => { for (let k = 0; k < 20; k++) { const a = []; for (let i = 0; i < 3000; i++) a.push('k' + (i * 7919) % 3001); a.sort(); } });
T('spread', () => { const o = { a: 1, b: 2, c: 3 }; for (let i = 0; i < 100000; i++) ({ ...o, d: i }); });
T('instanceof', () => { const o = new Q(1); let n = 0; for (let i = 0; i < 300000; i++) if (o instanceof P) n++; });
T('for of', () => { const a = [1, 2, 3]; let n = 0; for (let i = 0; i < 200000; i++) for (const x of a) n += x; });
T('proxy', () => { const p = new Proxy({ a: 1 }, { get: (o, k) => o[k] }); let n = 0; for (let i = 0; i < 200000; i++) n += p.a; });
