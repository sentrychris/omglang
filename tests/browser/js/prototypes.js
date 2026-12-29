// The property `prototype` of functions, classes and built-in constructors: who may change it.
// TypeScript's `__extends` gives a function a new one after its parent was made read only (stripe.com).
"use strict"
const t = (name, f) => { try { console.log(name, String(f())) } catch (e) { console.log(name, e.name + ": " + e.message) } }
const fixed = class { }
const sealed = function () { }
Object.defineProperty(sealed, "prototype", { writable: false })

for (const [name, B] of [["Error", Error], ["Promise", Promise], ["class", fixed], ["sealed", sealed], ["function", function () { }]]) {
    t(name + ": a function below it", () => {
        function A() { }
        Object.setPrototypeOf(A, B)
        A.prototype = Object.create(B.prototype, { constructor: { value: A } })
        return new A() instanceof B
    })
    t(name + ": an arrow below it", () => {
        const A = () => 1
        Object.setPrototypeOf(A, B)
        A.prototype = 5
        return A.prototype
    })
    t(name + ": delete", () => delete B.prototype)
    t(name + ": set", () => { B.prototype = B.prototype; return "yes" })
    t(name + ": is", () => {
        const d = Object.getOwnPropertyDescriptor(B, "prototype")
        return [d.writable, d.enumerable, d.configurable, Object.keys(B).length]
    })
}
t("frozen", () => { function A() { } Object.freeze(A); A.prototype = 1 })
t("not extensible", () => { function A() { } Object.preventExtensions(A); A.prototype = 1; return A.prototype })
t("arrow", () => { const a = () => 1; a.prototype = 1; return [delete a.prototype, "prototype" in a] })
