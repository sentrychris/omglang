// Reflect.set() and Reflect.get() for another object than the one that is asked: where the value goes, who can say no.
const show = o => JSON.stringify(Object.getOwnPropertyNames(o).map(k => { const d = Object.getOwnPropertyDescriptor(o, k); return [k, 'value' in d ? d.value : [typeof d.get, typeof d.set], +!!d.writable, +d.enumerable, +d.configurable] }))
{
  // the question by which core-js finds out about old browsers
  const t = Object.defineProperty({}, 'a', { configurable: true })
  console.log(Reflect.set(Object.getPrototypeOf(t), 'a', 1, t), {}.a, t.a)
}
let seed = 11
const rand = n => { seed = (seed * 48271) % 2147483647; return seed % n }
const pick = l => l[rand(l.length)]
const kinds = {
  none: () => null, plain: o => { o.x = 1 },
  fixed: o => Object.defineProperty(o, 'x', { value: 2, configurable: true, enumerable: true }),
  hidden: o => Object.defineProperty(o, 'x', { value: 3, writable: true, configurable: true }),
  setter: (o, n) => Object.defineProperty(o, 'x', { get() { return this.kept }, set(v) { this.kept = n + ' ' + v }, configurable: true }),
  getter: o => Object.defineProperty(o, 'x', { get() { return 5 }, configurable: true }),
  closed: o => Object.preventExtensions(o),
}
const names = Object.keys(kinds)
const make = (n, proto) => { const o = Object.create(proto), k = pick(names); kinds[k](o, n); return [o, k] }
for (let i = 0; i < 150; i++) {
  const [top, a] = make('top', null), [low, b] = make('low', top), [other, c] = make('other', rand(3) ? Object.prototype : low)
  let to = other, how = c
  if (rand(4) == 0) { to = new Proxy(other, rand(2) ? {} : { defineProperty(t, k, d) { if (k === 'x') how += ' ' + JSON.stringify(d); return Reflect.defineProperty(t, k, d) } }); how += ' in a proxy' }
  if (rand(12) == 0) to = pick([7, 'text', null, undefined])
  const from = rand(5) ? low : new Proxy(low, {})
  const good = Reflect.set(from, 'x', i, to)
  console.log(a, b, how, good, show(top), show(low), show(other), Reflect.get(from, 'x', to === null || to === undefined ? {} : to))
}
{
  const list = [1, 2, 3], o = {}
  console.log(Reflect.set(list, 'length', 1, o), list.length, show(o), Reflect.set(list, 1, 'b', o), list.join(), show(o))
  console.log(Reflect.set({}, 1, 'c', list), list.join())
  class A { set y(v) { this.z = v } }
  class B extends A { put(v) { super.y = v; super.w = v; return this } }
  console.log(JSON.stringify(new B().put(4)), 'w' in A.prototype)
  const p = new Proxy({ n: 1 }, { set(t, k, v, r) { return Reflect.set(t, k, v + 1, r) } })
  p.n = 5; p.m = 6
  console.log(JSON.stringify(p))
}
