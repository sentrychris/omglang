// Templates, escapes, names of symbols and of private members, small things that a class or a
// prototype says about itself, and the value of eval()
function t(f) { try { const r = f(); console.log(JSON.stringify(r)); } catch (e) { console.log(e.name); } }
const own = (s, ...v) => [Object.isFrozen(s), Object.isFrozen(s.raw), [...s], [...s.raw], v], ev = eval;
t(() => own`a${1}\n`);
t(() => own`\u{41}\x41${2}\unknown \xg \u{110000} \01 \9`);
t(() => ev('String.raw`\\usepackage{x} ${1}\\xerox`')); t(() => ev('`\\usepackage`')); t(() => ev('`\\01`')); t(() => ev('`\\0`')); t(() => ev('`\\8`'));
t(() => ev('own2 = (s) => [s[0], s.raw[0]]; own2`a\r\nb\rc\\\r\nd`'));
t(() => { const d = Object.getOwnPropertyDescriptor(((s) => s)`a`, 'raw'); return [d.writable, d.enumerable, d.configurable]; });
t(() => { 'use strict'; ((s) => { s[0] = 'b'; return s; })`a`; }); t(() => { 'use strict'; ((s) => { s.push(1); return s; })`a`; });
const once = () => ((s) => s)`x`; t(() => once() === once());
t(() => ev('"a\\\r\nb\\\nc\\\u2028d\\\u2029e"')); t(() => ev("'\u2028\u2029'").length); t(() => ev('"\\08 \\8"')); t(() => ev('"\\101\\7"').length);
const s = Symbol('q'), u = Symbol(), e = Symbol('');
const o = { [s]() {}, [u]() {}, [e]() {} };
t(() => { throw new TypeError; });
t(() => [o[s].name, o[u].name, o[e].name, String(u), u.description === undefined, e.description]);
t(() => { const f = { [u]: () => {}, [s]: class {}, [e]: function () {} }; return [f[u].name, f[s].name, f[e].name]; });
t(() => { const d = Object.getOwnPropertyDescriptor({ get [s]() { return 1; }, set [u](v) {} }, s); return d.get.name; });
t(() => { const d = Object.getOwnPropertyDescriptor({ get [s]() { return 1; }, set [u](v) {} }, u); return d.set.name; });
class P { #a = 1; #\u0062 = 2; #\u{63}() { return 3; } static #d\u{65} = 4; get() { return [this.#\u0061, this.#b, this.#c(), P.#de, #\u{61} in this]; } }
t(() => new P().get());
t(() => [Array, Map, Set, Promise, RegExp, ArrayBuffer].map((c) => c[Symbol.species] === c));
t(() => [Reflect, new WeakRef({}), new WeakMap, Math, JSON, globalThis.Intl, new Map().entries(), 'a'.matchAll(/a/g), [][Symbol.iterator](), ''[Symbol.iterator](), (function* () { })(), (async () => { })(), new Date, null].map((x) => Object.prototype.toString.call(x)));
t(() => Object.keys(Array.prototype[Symbol.unscopables])); t(() => Object.getPrototypeOf(Array.prototype[Symbol.unscopables]));
t(() => ev('var values = "mine"; with ([1, 2]) { values + length + typeof push }'));
t(() => [Object.getOwnPropertyDescriptor(Map.prototype, 'size').get.name, Object.getOwnPropertyDescriptor(Map, Symbol.species).get.name]);
// the value of eval()
for (const text of ['with({a:1}){a}', 'if(1){5}', '5; if(0){6}', '5; if(1){}', 'for(var i=0;i<3;i++){i}', 'for(var j=0;j<0;j++){j}', 'for(const x of [1,2]){x*2}', 'for(const k in {q:1}) k',
    'try{7}finally{8}', 'try{throw 4}catch(e){e+1}finally{8}', 'switch(1){case 1:9}', '5;var x=3', '5;{}', '5;;', '{6}', 'do{6}while(0)', 'a:{7;break a}', 'function f(){8}', '4; function f(){8}', '',
    'if(1){(function(){9})()}', 'while(1){3;break}', '1;while(1){break}', 'class A{}', '"use strict"', 'if(1){let y=2;y+1}', '3;let z=4', 'throw 1'])
    t(() => [text, String(ev(text))]);
