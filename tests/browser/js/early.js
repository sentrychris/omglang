// let, const and class before their declaration has run, and constants
// that are given another value.
function t(name, f) {
  try { console.log(name, f()) } catch (e) { console.log(name, e.name, e.message) }
}
t("read", () => { let r = x; let x = 1; return r });
t("read in a function", () => { const f = () => x; let r = f(); let x = 1; return r });
t("read later", () => { const f = () => x; let x = 1; return f() });
t("declared function", () => { let r = 1; { try { f() } catch (e) { r = e.name } let y = 5; function f() { return y } r += f() } return r });
t("hoisted", () => { function f() { return a + b + new C().d } const a = 1, b = 2; class C { d = 3 } return f() });
t("hoisted too early", () => { let r = f(); const a = 1; function f() { return a } return r });
t("write", () => { x = 1; let x; return x });
t("write in a function", () => { const f = () => { x = 1 }; f(); let x; return x });
t("write later", () => { const f = () => { x = 7 }; let x; f(); return x });
t("typeof", () => { let r = typeof x; let x; return r });
t("typeof of nothing", () => typeof nothing);
t("itself", () => { let x = x + 1; return x });
t("itself in a function", () => { let x = (() => x)(); return x });
t("class", () => { let r = new A(); class A { } return r });
t("class above", () => { class B extends A { } class A { } return B });
t("undefined after", () => { let x; const f = () => x; return f() });
t("each turn", () => { let r = []; for (let i = 0; i < 3; i++) { try { (() => y)() } catch (e) { r.push(e.name) } let y = i; r.push((() => y)()) } return r.join() });
t("each turn, no function", () => { let r = []; for (const i of [1, 2]) { try { y } catch (e) { r.push(e.name) } let y = i; r.push(y) } return r.join() });
t("shadowed", () => { let x = 1; { try { x; return "no" } catch (e) { } let x = 2; } return x });
t("var is fine", () => { var r = x; var x = 1; return r });
t("argument stays", () => (function (x) { { try { x } catch (e) { return e.name } let x = 2 } })(1));
t("apart", () => { let r; try { q } catch (e) { r = e.name } let { q, w = () => q } = { q: 4 }; return r + w() });
t("array", () => { const f = () => [a, b]; let r; try { f() } catch (e) { r = e.name } const [a, b = 3] = [1]; return r + f() });
t("caught", () => { try { throw 1 } catch (e) { const f = () => z; try { f() } catch (g) { return g.name } let z; } });
t("generator", () => { function* g() { yield a; } const it = g(); let r; try { it.next() } catch (e) { r = e.name } const a = 1; return r + g().next().value });
t("nested", () => { const f = () => () => () => a; const g = f()(); let r; try { g() } catch (e) { r = e.name } let a = 9; return r + g() });
t("const", () => { const a = 1; a = 2; return a });
t("const +=", () => { const a = 1; a += 2; return a });
t("const ++", () => { const a = 1; a++; return a });
t("const in a function", () => { const a = 1; const f = () => { a = 2 }; f(); return a });
t("const before", () => { function f() { a = 2 } const a = 1; f(); return a });
t("const for", () => { for (const i = 0; i < 2; i++); return 1 });
t("const of", () => { let r = 0; for (const i of [1, 2]) { r += i } for (const i in { a: 1 }) { i = 2 } return r });
t("const apart", () => { const { a, b: [c] } = { a: 1, b: [2] }; try { a = 3 } catch (e) { c = 4 } return a + c });
t("const of an object", () => { const a = {}; a.b = 1; [a.c] = [2]; return JSON.stringify(a) });
t("order", () => { const a = 1; let r = []; try { a = (r.push("right"), 2) } catch (e) { r.push(e.name) } return r.join() });
t("counter", () => { const fs = []; for (let i = 0; i < 3; i++) fs.push(() => i); return fs.map(f => f()).join() });
t("in a class", () => { class A { static x = 1; static y = A.x + 1; static f() { return A.y } } return A.f() });
t("own name", () => { class A { m() { A = 1 } } new A().m(); return typeof A });
t("function name", () => { const f = function g() { g = 1; return typeof g }; return f() });
t("own name, let", () => (function n() { let n = 0; function inc() { n = n + 1 } inc(); return n })());
t("own name, let, strict", () => { "use strict"; return (function n() { let n = 0; const inc = () => { n++ }; inc(); return n })() });
t("own name, var", () => (function n() { var r = typeof n; var n = 1; return r + n })());
t("own name, function", () => (function n() { function n() { return 5 } return n() })());
t("own name, argument", () => (function n(n) { n = n + 1; return n })(1));
t("own name, class", () => (function n() { class n { } return typeof n + n.name })());
t("own name, inside", () => (function n() { n = 1; return (() => { n = 2; return typeof n })() })());
t("function name, strict", () => { "use strict"; const f = function g() { g = 1; return typeof g }; return f() });
