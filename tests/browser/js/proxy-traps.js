// Every trap of a proxy, for an object, an array, a function, an arrow function, a class and a
// proxy of one: which are asked, in which order, and what comes out. framer-motion makes its
// elements by a proxy of a function (`motion.div`; tailwindcss.com, cloudflare.com).
"use strict"
const say = v => typeof v == "symbol" ? String(v) : typeof v == "function" ? "f" : v === null || typeof v != "object" ? String(v) : Array.isArray(v) ? "[" + v.map(say) + "]" : "{" + Reflect.ownKeys(v).map(k => String(k) + ":" + say(v[k])) + "}"
const sym = Symbol("s")
const makers = {
    object: () => ({ a: 1, get b() { return this.a + 1 }, [sym]: 3 }),
    array: () => [1, 2, 3],
    function: () => function f(a, b) { return new.target ? { made: a } : a + b },
    arrow: () => (a, b) => a * b,
    class: () => class C { constructor(a) { this.a = a } static s = 5 },
    proxy: () => new Proxy(function g(a) { return a }, {}),
}
const does = {
    get: p => p.a, "get b": p => p.b, "get symbol": p => p[sym], length: p => p.length, name: p => p.name,
    set: p => { p.a = 7; return p.a }, "set new": p => { p.z = 7; return p.z }, has: p => ["a" in p, "nothing" in p],
    delete: p => { delete p.a; return "a" in p }, keys: p => Object.keys(p), names: p => Object.getOwnPropertyNames(p).sort(), all: p => Reflect.ownKeys(p).length,
    symbols: p => Object.getOwnPropertySymbols(p), "for in": p => { const out = []; for (const k in p) out.push(k); return out },
    spread: p => ({ ...p }), assign: p => Object.assign({}, p), entries: p => Object.entries(p), json: p => JSON.stringify(p),
    describe: p => Object.getOwnPropertyDescriptor(p, "a"), define: p => { Object.defineProperty(p, "d", { value: 4, enumerable: true, configurable: true }); return p.d },
    proto: p => Object.getPrototypeOf(p) === Object.prototype, "set proto": p => { Object.setPrototypeOf(p, null); return Object.getPrototypeOf(p) },
    "instance of": p => [p instanceof Object, p instanceof Function], extensible: p => Object.isExtensible(p), prevent: p => { Object.preventExtensions(p); return Object.isExtensible(p) },
    freeze: p => { Object.freeze(p); return Object.isFrozen(p) }, seal: p => { Object.seal(p); return [Object.isSealed(p), Object.isFrozen(p)] },
    call: p => p(2, 3), "call()": p => p.call(null, 2, 3), apply: p => Reflect.apply(p, null, [2, 3]), bind: p => p.bind(null, 2)(5), new: p => new p(4), extends: p => new (class extends p { })(6),
    typeof: p => typeof p, string: p => Object.prototype.toString.call(p), "is array": p => Array.isArray(p), own: p => [Object.hasOwn(p, "a"), p.hasOwnProperty("zz")],
    below: p => { const o = Object.create(p); o.a = 9; return [Object.keys(o), o.a] },
}
for (const kind in makers) {
    for (const what in does) {
        const out = [undefined, undefined].map((_, trapped) => {
            const asked = []
            const traps = {}
            if (trapped) for (const name of Object.getOwnPropertyNames(Reflect)) if (typeof Reflect[name] == "function") traps[name] = (...args) => { asked.push(name + (typeof args[1] == "string" ? " " + args[1] : "")); return Reflect[name](...args) }
            let r
            try { r = say(does[what](new Proxy(makers[kind](), traps))) } catch (e) { r = e.name }
            return trapped ? r + " <" + asked.join(", ") + ">" : r
        })
        console.log(kind, what + ":", out[0], out[1].startsWith(out[0] + " <") ? out[1].slice(out[0].length + 1) : out[1])
    }
}
// framer-motion
const made = new Map()
const motion = new Proxy((...args) => "a component of " + args, { get: (_, key) => key === "create" ? "how" : (made.has(key) || made.set(key, "component " + key), made.get(key)) })
console.log(motion.div, motion.create, motion("x"), motion.span, made.size, "div" in motion, motion.name)
const gone = Proxy.revocable(function () { }, {})
gone.revoke()
for (const f of [() => gone.proxy(), () => new gone.proxy(), () => gone.proxy.x, () => typeof gone.proxy, () => Object.keys(gone.proxy)]) try { console.log(f()) } catch (e) { console.log(e.name + ": " + e.message) }
