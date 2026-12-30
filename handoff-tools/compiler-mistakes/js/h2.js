const T = (n, f) => { try { const v = f(); console.log(n, typeof v == 'object' ? JSON.stringify(v) : Object.is(v, -0) ? '-0' : v); } catch (e) { console.log(n, e.name); } };
const mk = { obj: () => ({ a: 1 }), arr: () => [1, 2], empty: () => ({}), none: () => [], fn: () => function f() { }, cls: () => new (class { x = 1; })() };
const lock = { freeze: Object.freeze, seal: Object.seal, prevent: Object.preventExtensions, nothing: x => x };
for (const m in mk) for (const l in lock) {
  const n = m + ' ' + l + ' ';
  T(n + 'state', () => { const o = lock[l](mk[m]()); return [Object.isFrozen(o), Object.isSealed(o), Object.isExtensible(o)]; });
  T(n + 'delete', () => { 'use strict'; const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; return delete o[k]; });
  T(n + 'delete sloppy', () => { const o = lock[l](mk[m]()); const k = Object.keys(o)[0] ?? 'zz'; const r = delete o[k]; return [r, k in o]; });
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
