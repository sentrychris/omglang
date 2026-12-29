// Names of properties that begin with "@@", as the engine's own names of
// symbols do. Libraries have such: immutable.js, redux, transducers.
function say(n, f) { let r; try { r = f() } catch (e) { r = e.name + ": " + e.message } console.log(n, typeof r == "string" ? r : JSON.stringify(r)) }
const names = ["@", "@@", "@x", "@@x", "@@iterator", "@@toStringTag", "@@12:x", "@@@@x", "@@__KEYED__@@", "@@#x", "@@sym:1", "@@toPrimitive"]
for (const k of names) say(k, () => {
    const o = {}
    o[k] = 1
    const out = [Object.keys(o), o[k], k in o, Object.getOwnPropertySymbols(o).length, JSON.stringify(o), String(o), `${[...Object.entries(o)]}`]
    for (const n in o) out.push(n)
    out.push(delete o[k], k in o, Object.keys(o).length)
    return out
})
const K = "@@k", T = "@@toStringTag"
say("literal", () => { const o = { "@@k": 1, ["@@l"]: 2, "@@m"() { return this["@@k"] }, get "@@g"() { return 7 }, set "@@g"(v) { this.v = v } }; o["@@g"] = 3; return [o[K], o["@@l"], o["@@m"](), o["@@g"], o.v, o["@@m"].name, Object.getOwnPropertyDescriptor(o, "@@g").get.name, Object.keys(o)] })
say("class", () => { class A { "@@k" = 5; static "@@s" = 6; "@@m"() { return 1 } #x = 9; has(o) { return #x in o } get x() { return this.#x } }; class B extends A { "@@m"() { return super["@@m"]() + 1 } } const b = new B; return [b[K], A["@@s"], b["@@m"](), b.x, b.has(b), b.has({ "@@#x": 1 }), Object.getOwnPropertyNames(A.prototype), Object.keys(b)] })
say("taken apart", () => { const { "@@k": a, "@@toStringTag": b, ...rest } = { "@@k": 1, "@@toStringTag": 2, "@@z": 3, q: 4 }; return [a, b, rest, { ...rest, "@@y": 1 }] })
say("copied", () => [Object.assign({}, { [K]: 1 }, { "@@z": 2 }), Object.fromEntries([[K, 1], ["b", 2]]), structuredCloneLike({ [K]: [1] })])
function structuredCloneLike(v) { return JSON.parse(JSON.stringify(v)) }
say("described", () => { const o = {}; Object.defineProperty(o, K, { value: 1, enumerable: false }); Object.defineProperties(o, { "@@l": { value: 2, enumerable: true } }); return [Object.keys(o), Object.getOwnPropertyNames(o), Object.getOwnPropertyDescriptor(o, K), Object.getOwnPropertyDescriptors(o), o.hasOwnProperty(K), Object.hasOwn(o, "@@l"), o.propertyIsEnumerable(K)] })
say("all keys", () => Reflect.ownKeys({ [K]: 1, [Symbol.iterator]: 2, a: 3, 1: 4, [Symbol("s")]: 5 }).map(String))
say("reflect", () => { const o = {}; Reflect.set(o, K, 1); return [Reflect.get(o, K), Reflect.has(o, K), Reflect.deleteProperty(o, K), Reflect.has(o, K)] })
say("proxy", () => { const seen = []; const p = new Proxy({ [K]: 1 }, { get(t, k) { seen.push("get " + String(k)); return t[k] }, has(t, k) { seen.push("has " + String(k)); return k in t }, ownKeys(t) { return [...Reflect.ownKeys(t)] } }); return [p[K], K in p, Object.keys(p), Object.entries(p), JSON.stringify(p), seen] })
say("json", () => [JSON.parse('{"@@k":{"@@l":[1]},"@@iterator":2}', function (k, v) { return k == "@@l" ? [k, ...v] : v }), JSON.stringify({ [K]: 1, "@@l": 2, z: 3 }, [K, "z"]), JSON.stringify({ [K]: 1 }, (k, v) => k == K ? k + v : v)])
say("tags stay", () => { const o = { [T]: "Wrong", "@@iterator": 1 }; return [String(o), typeof o[Symbol.iterator], o[Symbol.toStringTag] === undefined, { [Symbol.toStringTag]: "Right" } + ""] })
say("copied from above", () => { function P() { } P.prototype[K] = true; function Q() { } Object.keys(P.prototype).forEach(k => { Q.prototype[k] = P.prototype[k] }); return [new P()[K], new Q()[K]] })
say("frozen", () => { "use strict"; const o = Object.freeze({ [K]: 1 }); o[K] = 2; return o })
say("nothing there", () => undefined[K])
say("null there", () => { null[K] = 1 })
say("grouped", () => Object.groupBy([1, 2, 3], x => x % 2 ? K : "even"))
say("arrays", () => { const a = [1]; a["@@redux"] = 2; return [a["@@redux"], Object.keys(a), a.length] })
say("words", () => "s"["@@iterator"] === undefined && 5["@@k"] === undefined)
var many = 0; for (let i = 0; i < 1000; i++) { const o = {}; o["@@" + i] = i; for (const k in o) many += o[k] } console.log(many)
