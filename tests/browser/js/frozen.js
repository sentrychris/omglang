// setters behind frozen objects, and what cannot be deleted; the answers are node's
class A { get u() { return this._u } set u(v) { this._u = v } }
Object.freeze(A.prototype); Object.freeze(A);
const a = new A(); a.u = 5; console.log(a.u);
const o = Object.freeze({ get x() { return this.y }, set x(v) { console.log("set", v) }, z: 1 });
o.x = 3; const p = Object.create(o); p.x = 4; try { "use strict"; p.z = 2; } catch (e) { console.log(e.message) } console.log(p.z);
(function () { "use strict"; o.x = 7; p.x = 8; try { p.z = 2 } catch (e) { console.log(e.message) } try { o.z = 2 } catch (e) { console.log(e.message) } try { o.w = 2 } catch (e) { console.log(e.message) } })();
const q = Object.preventExtensions({ get x() { return 1 }, set x(v) { console.log("q", v) } }); q.x = 9;
const r = Object.seal({ set x(v) { console.log("r", v) } }); r.x = 9; Object.create(r).x = 10;
const s = {}; Object.defineProperty(s, "x", { get() { return 1 }, set(v) { console.log("s", v) } }); s.x = 11; Object.freeze(s); s.x = 12;
for (const k of ["x", "z"]) { Object.assign(p, {}); try { Object.assign(p, { [k]: 13 }) } catch (e) { console.log(e.message) } }
o[Symbol.iterator] = 1; o.x += 1; o.x++; const { x } = o; [o.x] = [14]; ({ x: o.x } = { x: 15 });
const t = f => { try { return f() } catch (e) { return e.name + ": " + e.message } };
{
    const a = [1, 2];
    console.log(Reflect.set(a, 0, 5), a[0], Reflect.set(a, "1", 6), a[1], Reflect.set(a, 4, 7), a.length);
    console.log(t(() => { "use strict"; return delete a.length }), delete a.length, a.length);
    const c = Object.create([1, 2]);
    c.length = 9;
    console.log(c.length, Object.keys(c).join());
    c[0] = 4;
    console.log(c[0], Object.keys(c).join());
    const w = Object.create(function () { });
    w.prototype = 5;
    console.log(w.prototype, Object.keys(w).join());
    // a class whose prototype is frozen keeps its setters
    const kept = [];
    class Shape { #n = 0; get n() { return this.#n } set n(v) { kept.push(v); this.#n = v } get only() { return 1 } }
    class Round extends Shape { constructor() { super(); this.n = 3; super.n = 4 } }
    for (const one of [Shape, Round]) { Object.freeze(one.prototype); Object.freeze(one) }
    const r = new Round();
    r.n++;
    console.log(r.n, kept.join(), t(() => { "use strict"; r.only = 2 }), t(() => { "use strict"; Shape.x = 2 }), t(() => { "use strict"; r.constructor = 2 }), t(() => { r.constructor = 2; return r.constructor === Round }));
}
