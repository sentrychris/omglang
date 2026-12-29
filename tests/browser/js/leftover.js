// The rest of an object pattern leaves out keys that are worked out too, and a
// for-in loop passes over what is deleted while it runs.
const k = 'a', s = Symbol('s');
{ const { [k]: x, ...rest } = { a: 1, b: 2 }; console.log(x, JSON.stringify(rest)); }
{ const { [1 + 1]: x, b, ...rest } = { 2: 1, b: 2, c: 3 }; console.log(x, b, JSON.stringify(rest)); }
{ const { [s]: x, ...rest } = { [s]: 1, b: 2 }; console.log(x, Object.getOwnPropertySymbols(rest).length); }
{ const { [s]: x, ...rest } = { [s]: 1, b: 2 }; console.log(rest[s]); }
{ const o = { [s]: 7, b: 2 }; const { b, ...rest } = o; console.log(rest[s]); }
{ let a, r; ({ [k]: a, ...r } = { a: 1, z: 2 }); console.log(a, JSON.stringify(r)); }
(({ [k]: a, ...r }) => console.log(a, JSON.stringify(r)))({ a: 1, z: 2 });
{ const { 0: a, ...r } = "uvw"; console.log(a, JSON.stringify(r)); }
{ const { 0: a, ...r } = [4, 5]; console.log(a, JSON.stringify(r)); }
{ let n = 0; const { [(n++, 'q')]: a, ['w' + n]: b, ...r } = { q: 1, w1: 2, w2: 3 }; console.log(a, b, n, JSON.stringify(r)); }
{ const o = { a: 1, b: 2, c: 3 }; const seen = []; for (const x in o) { seen.push(x); delete o.b; o.d = 1; } console.log(seen.join()); }
{ const o = [1, 2, 3]; const seen = []; for (const x in o) { seen.push(x); o.length = 1; } console.log(seen.join()); }
{ const p = { x: 1 }, o = Object.create(p); o.y = 1; const seen = []; for (const x in o) { seen.push(x); delete p.x; } console.log(seen.join()); }
{ const o = { a: 1, b: 1 }; const seen = []; for (const x in o) { seen.push(x); delete o.b; o.b = 2; } console.log(seen.join()); }
// delete behind ?.
{
    let none = null, o = { p: 1, q: { r: 2 }, f() { return this.q; } };
    console.log(delete none?.a, delete none?.a.b, delete none?.["a"], delete none?.a?.b.c, delete o?.p, delete o?.q?.r, delete o?.f().z, JSON.stringify(o));
    console.log((none?.x ?? 1) + (delete none?.a ? 1 : 0), [delete none?.[none.a], none?.b.c]);
}
console.log((() => { "use strict"; try { return delete "abc"[1]; } catch (e) { return e.name; } })(), delete "abc"[7], delete (5).x);
