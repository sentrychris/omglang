// What can still be done to an object that is frozen, sealed or takes nothing
// new, and what calls that change it say. (An array here has no holes: what
// `delete` leaves in one is in differences.js.)
const T = (n, f) => { try { const v = f(); console.log(n, typeof v == 'object' ? JSON.stringify(v) : Object.is(v, -0) ? '-0' : v); } catch (e) { console.log(n, e.name); } };
const mk = { obj: () => ({ a: 1 }), arr: () => [1, 2], empty: () => ({}), none: () => [], fn: () => function f() { }, cls: () => new (class { x = 1; })() };
const lock = { freeze: Object.freeze, seal: Object.seal, prevent: Object.preventExtensions, nothing: x => x };
for (const m in mk) for (const l in lock) {
  const n = m + ' ' + l + ' ';
  if (m != 'fn' || l != 'prevent') T(n + 'state', () => { const o = lock[l](mk[m]()); return [Object.isFrozen(o), Object.isSealed(o), Object.isExtensible(o)]; });
  T(n + 'delete', () => { 'use strict'; const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; return delete o[k]; });
  if (!Array.isArray(mk[m]()) || l != 'prevent' && l != 'nothing') T(n + 'delete sloppy', () => { const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; const r = delete o[k]; return [r, k in o]; });
  T(n + 'reflect delete', () => { const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; return Reflect.deleteProperty(o, k); });
  T(n + 'change', () => { 'use strict'; const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; o[k] = 5; return o[k]; });
  T(n + 'add', () => { 'use strict'; const o = lock[l](mk[m]()); o.q = 5; return o.q; });
  T(n + 'add 7', () => { 'use strict'; const o = lock[l](mk[m]()); o[7] = 5; return o[7]; });
  T(n + 'reflect set', () => { const o = lock[l](mk[m]()); return [Reflect.set(o, 'a', 3), o.a]; });
  T(n + 'define', () => { const o = lock[l](mk[m]()); Object.defineProperty(o, 'q', { value: 1 }); return o.q; });
  T(n + 'define a', () => { const o = lock[l](mk[m]()); Object.defineProperty(o, 'a', { value: 7 }); return o.a; });
  T(n + 'reflect define', () => { const o = lock[l](mk[m]()); return Reflect.defineProperty(o, 'q', { value: 1 }); });
  T(n + 'proto', () => { const o = lock[l](mk[m]()); Object.setPrototypeOf(o, { z: 1 }); return o.z; });
  T(n + 'proto same', () => { const o = lock[l](mk[m]()); Object.setPrototypeOf(o, Object.getPrototypeOf(o)); return 1; });
  T(n + 'reflect proto', () => { const o = lock[l](mk[m]()); return Reflect.setPrototypeOf(o, null); });
  T(n + '__proto__', () => { 'use strict'; const o = lock[l](mk[m]()); o.__proto__ = { z: 1 }; return o.z; });
  T(n + 'desc', () => { const o = lock[l](mk[m]()); return Object.getOwnPropertyDescriptor(o, Object.keys(o)[0] ?? 'zz') ?? 'none'; });
  if (Array.isArray(mk[m]())) for (const c of ['o.push(3)', 'o.push()', 'o.pop()', 'o.shift()', 'o.unshift(1)', 'o.unshift()', 'o.splice(0,1)', 'o.splice(0,1,9)', 'o.splice(0,0,9)', 'o.splice(0,0)', 'o.sort()', 'o.reverse()', 'o.fill(3)', 'o.copyWithin(0,1)', 'o.length=0', 'o.length=2', 'o.length=5', 'o[0]=3', 'o.toSorted()', 'o.concat(1)', '[o[0],o[1]]=[5,6]'])
    T(n + c, () => { 'use strict'; const o = lock[l](mk[m]()); const r = new Function('o', '"use strict"; return ' + c)(o); return [r, o, o.length]; });
}
T('cyclic', () => { const a = {}, b = Object.create(a); Object.setPrototypeOf(a, b); });
T('cyclic __proto__', () => { const a = {}; a.__proto__ = a; });
T('no prototype', () => Object.setPrototypeOf({}, 1));
T('of a number', () => Object.setPrototypeOf(1, {}));
T('of nothing', () => Object.setPrototypeOf(null, {}));
T('assign', () => Object.assign(Object.freeze({ a: 1 }), { a: 2 }));
T('assign getter', () => Object.assign({ get a() { return 1; } }, { a: 2 }));
T('assign more', () => Object.assign(Object.preventExtensions({}), { a: 2 }));
T('assign letters', () => Object.assign("abc", "x"));
T('letter', () => { 'use strict'; new String("abc")[0] = "x"; });
T('primitives', () => [1, "a", null, undefined, Symbol()].map(x => [Object.isFrozen(x), Object.isSealed(x), Object.isExtensible(x)]));
T('reflect', () => [Reflect.isExtensible({}), Reflect.isExtensible(Object.freeze([])), Reflect.preventExtensions({})]);
T('reflect wrong', () => Reflect.isExtensible(1));
T('reflect wrong 2', () => Reflect.preventExtensions("a"));
