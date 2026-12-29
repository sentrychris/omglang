// What an object pattern leaves for its rest
function say(n, f) { let r; try { r = f() } catch (e) { r = e.name + ": " + e.message } console.log(n, typeof r == "string" ? r : JSON.stringify(r)) }
// Names that a pattern works out are not in its rest either.
say("rest", () => { const id = "b", s = Symbol("s"), n = 1; let k = 0; const { [id]: b, [s]: t, [n]: one, ["c" + k++]: c = 5, a, ...rest } = { a: 1, b: 2, [s]: 3, 1: 4, d: 6 }; return [a, b, t, one, c, rest, Object.getOwnPropertySymbols(rest).length] })
say("rest of a parameter", () => { const without = (key, { [key]: gone, ...rest }) => [gone, rest]; let x, y; ({ ["p"]: x, ...y } = { p: 1, q: 2 }); return [without("a", { a: 1, b: 2 }), without("z", { a: 1, b: 2 }), x, y] })
say("order", () => { const seen = []; const key = n => (seen.push(n), n); const { [key("a")]: a = seen.push("no a"), [key("b")]: b, ...rest } = { b: 1, c: 2 }; return [a, b, rest, seen] })
say("a list in it", () => { const { [`l${1}`]: [x, ...more], ...rest } = { l1: [1, 2, 3], l2: 4 }; return [x, more, rest] })
say("assigned to places", () => { const o = {}, k = "z"; ({ [k]: o.first, ...o.rest } = { z: 1, y: 2 }); return o })
say("in a loop", () => { const out = []; for (const { [out.length]: x, ...rest } of [["a", "b"], ["c", "d"]]) out.push([x, rest]); return out })
say("of a proxy", () => { const { ["a"]: a, ...rest } = new Proxy({ a: 1, b: 2 }, {}); return [a, rest] })
