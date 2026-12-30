// What Object.keys(), for-in and spreading see of a proxy that tells its keys.
const log = [];
const wrap = (o, more = {}) => new Proxy(o, { ownKeys(t) { log.push("keys"); return Reflect.ownKeys(t); }, ...more });
const hidden = Object.defineProperty({ a: 1, b: 2 }, "c", { value: 3, enumerable: false });
for (const o of [[5, 6], hidden, "xy"]) {
    const p = wrap(Object(o));
    console.log(Object.keys(p).join(), JSON.stringify(Object.entries(p)), Object.getOwnPropertyNames(p).sort().join(), JSON.stringify({ ...p }));
    const seen = []; for (const k in p) seen.push(k); console.log(seen.join());
}
const told = wrap({ a: 1 }, { ownKeys: () => ["a", "b", "z"], getOwnPropertyDescriptor: (t, k) => k == "z" ? undefined : { value: 1, enumerable: k == "b", configurable: true } });
console.log(Object.keys(told).join(), Reflect.ownKeys(told).join());
console.log(Object.keys(wrap({ a: 1 }, { ownKeys: () => ["a", "b"] })).join(), log.length);
