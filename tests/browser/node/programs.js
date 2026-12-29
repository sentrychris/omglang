// node programs.js SEED N: a script of N random functions, each run and what it does printed: statements, patterns, closures, classes,
// generators, async functions, promises, proxies. For run.sh
let s = +process.argv[2] * 7919 + 13; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const ri = n => Math.floor(r() * n), pick = a => a[ri(a.length)];
let vars, depth, inGen, inAsync, loops, labels, uid = 0, inFn, inClass;
const lit = () => pick(['0', '1', '2', '-1', '3', '1.5', '"a"', '"bc"', '""', 'true', 'false', 'null', 'undefined', '[1,2,3]', '[]', '{a:1,b:2}', '[[1,2],[3,4]]', '{a:{b:[5]}}', 'NaN', '"12"']);
const ob = t => t[0] == '{' || /^[-\d]/.test(t) ? '(' + t + ')' : t;
const v = () => vars.length ? pick(vars) : 'g0';
const wv = () => { const w = vars.filter(x => !x.startsWith('k')); return w.length ? pick(w) : 'g0'; };
function pat(d, decl) { // a pattern that declares names, or one that assigns to them
  const nm = () => { if (decl) { const n = decl + uid++; decl2.push(n); return n; } return r() < .8 ? wv() : 'O.' + pick(['p', 'q']); };
  const one = () => { let t = d > 0 && r() < .3 ? pat(d - 1, decl) : nm(); if (r() < .35) t += ' = ' + ex(1); return t; };
  if (r() < .5) { const a = []; for (let i = 1 + ri(3); i > 0; i--) a.push(r() < .15 ? '' : one()); if (r() < .3) a.push('...' + nm()); return '[' + a.join(', ') + ']'; }
  const a = []; for (let i = 1 + ri(3); i > 0; i--) { const k = pick(['a', 'b', 'length', '"x y"', '[' + ex(0) + ']', '0']); a.push(k + ': ' + one()); }
  if (r() < .25) a.push('...' + nm()); return '{' + a.join(', ') + '}';
}
let decl2 = [];
function ex(d) {
  if (d <= 0) return r() < .55 ? v() : ob(lit());
  switch (ri(40)) {
    case 0: case 1: case 2: return `(${ex(d - 1)} ${pick(['+', '-', '*', '%', '<', '>', '===', '==', '!=', '&', '|', '^', '<<', '>>>', '&&', '||', ','])} ${ex(d - 1)})`;
    case 3: return `(${ex(d - 1)} ? ${ex(d - 1)} : ${ex(d - 1)})`;
    case 4: return `(${ex(d - 1)} ?? ${ex(d - 1)})`;
    case 5: return `(${wv()}${pick(['++', '--'])})`;
    case 6: return `(${wv()} ${pick(['=', '+=', '-=', '??=', '||=', '&&=', '*=', '|='])} ${ex(d - 1)})`;
    case 7: return `[${ex(d - 1)}, ${r() < .4 ? '...' + pick(['[7,8]', '"xy"', 'It(' + ri(4) + ')', ex(0)]) : ex(d - 1)}]`;
    case 8: return `({a: ${ex(d - 1)}, ${pick(['b', '[' + ex(0) + ']', '"c d"', '1'])}: ${ex(d - 1)}${r() < .3 ? ', ...' + ex(0) : ''}})`;
    case 9: return `${ex(d - 1)}?.${pick(['a', 'b', 'length', '[0]', '[1]?.a', 'a?.b', 'toString()'])}`;
    case 10: return `${ex(0)}.${pick(['a', 'length', 'b'])}`;
    case 11: return `${pick(['typeof ', '!', '-', '+', 'void ', '~'])}${ex(d - 1)}`;
    case 12: { const n = 'p' + uid++; const o = vars; vars = vars.concat(n); const g = [inGen, inAsync]; inGen = inAsync = false; const b = ex(d - 1); [inGen, inAsync] = g; vars = o; return `((${n}${r() < .3 ? ' = ' + ex(0) : ''}) => ${b})(${r() < .7 ? ex(d - 1) : ''})`; }
    case 13: return '`' + `x\${${ex(d - 1)}}y\${${ex(0)}}` + '`';
    case 14: return `C(${ex(d - 1)}, ${ex(d - 1)})`;
    case 15: return `S(${ex(d - 1)})`;
    case 16: return `(${pat(1, '')} = ${pick(['[1,[2],3]', '({a:4,b:[5,6],length:2})', ex(d - 1), '"uvw"', 'It(3)'])})`;
    case 17: return `[${ex(0)}, ${ex(0)}, 3].map((x, i) => ${pick(['x + i', 'i', 'L("m", x)', '[x]'])})`;
    case 18: if (inGen) return `(yield ${ex(d - 1)})`; if (inAsync) return `(await ${ex(d - 1)})`; return `[...G(${ri(4)})]`;
    case 19: if (inGen) return `(yield* ${pick(['[1,2]', 'G(2)', 'It(2)', '"ab"'])})`; return `Math.max(${ex(d - 1)}, ...${pick(['[1,2]', 'G(3)'])})`;
    case 20: return `L(${ex(d - 1)}, ${ri(100)})`;
    case 21: return `new K(${ex(d - 1)}).${pick(['x', 'm()', 'n(2)', 'g', 'y', 's()', 'g = 4', 'h(1, 2)', '#z'.slice(1), 'constructor.st', 'constructor.t()'])}`;
    case 22: return `(delete ${pick(['O.p', 'O?.q', 'O[' + ex(0) + ']'])})`;
    case 23: return `(${ex(0)} ${pick(['in', 'instanceof'])} ${pick(['O', 'Array', 'Object', '[1,2]', 'K'])})`.replace(/instanceof (O|\[1,2\])\)/, 'instanceof Array)').replace(/in (Array|Object|K)\)/, 'in O)').replace('instanceof O)', 'instanceof K)');
    case 24: return `(function () { return ${pick(['arguments.length', 'arguments[0]', 'this === undefined', 'typeof this', '[...arguments]'])}; })(${ex(0)}, ${ex(0)})`;
    case 25: return `O.${pick(['p', 'q', 'f(' + ex(0) + ')', 'get', 'p++', 'q += 1'])}`;
    case 26: return `(${ex(0)}, eval("1+" + ${ri(9)}))`;
    case 27: return `T\`a\${${ex(d - 1)}}b\${${ex(0)}}\\n\``;
    case 28: return `({ get a() { return ${ex(0)}; }, set a(v) { L('sa', v); }, m() { return super.toString === Object.prototype.toString; } }).${pick(['a', 'a = 3', 'm()', 'a += 1', 'a ??= 2'])}`;
    case 29: return `P(${pick(['{a:1}', '[1,2,3]', 'O'])}).${pick(['a', 'length', 'p = 2', 'zz', 'hasOwnProperty("a")'])}`;
    case 30: return `Object.${pick(['keys', 'entries', 'values'])}(${pick(['P({a:1,b:2})', 'P([5,6])', 'O', '"ab"', ob(lit())].filter(x => x != 'null' && x != 'undefined'))})`;
    case 31: return `[${ex(0)}, ${ex(0)}, ${ex(0)}].${pick(['reduce((a, b) => [a, b])', 'filter((x, i) => ' + ex(0) + ')', 'some(x => ' + ex(0) + ')', 'flatMap(x => [x, 1])', 'find((x, i) => i == 1)', 'at(-1)', 'indexOf(' + ex(0) + ')', 'includes(' + ex(0) + ')', 'join()', 'entries().next()', 'reverse()', 'concat(' + ex(0) + ')', 'slice(1)', 'splice(1, 1)'])}`;
    case 32: return `AW(${pick(['async () => ', 'async function () { return '])}${ex(d - 1).replace(/yield\*?/g, 'void')}${''})`.replace(/^AW\(async function \(\) \{ return (.*)\)$/s, 'AW(async function () { return $1; })');
    case 33: return `new Promise((res, rej) => ${pick(['res', 'rej', 'res'])}(${ex(0)})).${pick(['then', 'finally', 'catch'])}(x => L('p', x, ${ex(0)})).catch(x => L('c', E(x)))`;
    case 34: return `(function (${'l' + uid++}, {a, b: [c = 1, ...e] = [], ...f} = {}, ...g) { return [a, c, e, f, g.length, arguments.length]; })(${ex(0)}, ${pick(['{a:1,b:[2,3],q:1}', 'undefined', '{b:"xyz"}', ''])})`;
    case 35: return `(class { static #p = ${ex(0)}; #q = 2; static g(o) { return #q in o ? o.#q++ : this.#p; } static { this.k = this.g({}); } get [Symbol.toStringTag]() { return 'TT'; } }).${pick(['k', 'g({})', 'name', 'length', 'prototype + ""'])}`;
    case 36: return `(${wv()} ${pick(['<<=', '>>=', '%=', '^=', '/='])} ${ex(0)})`;
    default: return ex(0);
  }
}
function block(d, n) { const o = vars, od = depth; depth = d; const t = []; const hoist = []; for (let i = 1 + ri(n || 4); i > 0; i--) t.push(st(d)); vars = o; depth = od; return '{ if (++steps > 3000) throw "steps"; ' + t.join('\n') + ' }'; }
function st(d) {
  if (d <= 0) return r() < .5 ? `L(${ex(1)});` : ex(1).replace(/^(\{|function|\[)/, '0, $1') + ';';
  switch (ri(29)) {
    case 0: case 1: { const n = pick(['l', 'k', 'w']) + uid++; const t = `${{ l: 'let', k: 'const', w: 'var' }[n[0]]} ${n} = ${ex(2)};`; vars = vars.concat(n); return t; }
    case 2: { decl2 = []; const kw = pick([['let', 'l'], ['const', 'k'], ['var', 'w']]); const p = pat(2, kw[1]); const ns = decl2; const t = `${kw[0]} ${p} = ${pick(['[1,[2,3],"q"]', '{a:4,b:[5,6],length:2,"x y":{a:1}}', ex(1), 'It(3)', '"uvw"'])};`; vars = vars.concat(ns); return t; }
    case 3: case 4: return `if (${ex(2)}) ${block(d - 1)}${r() < .5 ? ' else ' + block(d - 1) : ''}`;
    case 5: case 6: { const i = 'k' + uid++, o = vars; vars = vars.concat(i); loops++; const lb = r() < .3 ? 'z' + uid++ : ''; if (lb) labels.push(lb); const t = `${lb ? lb + ': ' : ''}for (let ${i} = 0; ${i} < ${1 + ri(4)}; ${i}++) ${block(d - 1)}`; if (lb) labels.pop(); loops--; vars = o; return t; }
    case 7: { decl2 = []; const o = vars; const p = r() < .6 ? (decl2.push('k' + uid), 'k' + uid++) : pat(1, 'k'); const src = pick(['[1,2,3]', '"héy"', 'It(4)', 'G(3)', '[[1,2],[3]]', 'new Map([[1,2],[3,4]])', ex(1)]); vars = vars.concat(decl2); loops++; const lb = r() < .3 ? 'z' + uid++ : ''; if (lb) labels.push(lb); const t = `${lb ? lb + ': ' : ''}for (const ${p} of ${src}) ${block(d - 1)}`; if (lb) labels.pop(); loops--; vars = o; return t; }
    case 8: { const i = 'k' + uid++, o = vars; vars = vars.concat(i); loops++; const t = `for (const ${i} in ${pick(['{a:1,b:2}', '[5,6]', 'O', '"xy"', ex(1)])}) ${block(d - 1)}`; loops--; vars = o; return t; }
    case 9: { loops++; const c = 'c' + uid++; const t = `{ let ${c} = 0; ${r() < .5 ? `while (${c}++ < ${1 + ri(3)}) ${block(d - 1)}` : `do ${block(d - 1)} while (${c}++ < ${ri(3)});`} }`; loops--; return t; }
    case 10: case 11: { const e = 'l' + uid++; const o = vars; const a = block(d - 1); vars = vars.concat(e); const b = block(d - 1); vars = o; const k = ri(3); return `try ${a}${k != 1 ? ` catch (${e}) ${b.replace('{', `{ L(E(${e}));`)}` : ''}${k ? ' finally ' + block(d - 1) : ''}`; }
    case 12: return r() < .5 ? `throw ${pick(['new Error("e")', ex(1), 'new TypeError("t")'])};` : `L(${ex(1)});`;
    case 13: if (loops) return pick(['break;', 'continue;', ...labels.map(l => `break ${l};`), ...labels.map(l => `continue ${l};`)]); return `L(${ex(2)});`;
    case 14: return r() < .4 ? `return ${ex(2)};` : `L(${ex(2)});`;
    case 15: { const nl = loops; const cs = []; loops++; const o = vars; const sl = labels; labels = []; const L0 = labels; const n = 1 + ri(4), df = ri(n + 1); for (let i = 0; i < n; i++) { if (i == df) cs.push(`default: L("d");${r() < .5 ? ' break;' : ''}`); const b = block(d - 1, 2).replace(/continue;/g, 'break;'); cs.push(`case ${ob(lit())}: ${b}${r() < .5 ? ' break;' : ''}`); } loops = nl; labels = sl; vars = o; return `switch (${ex(1)}) { ${cs.join('\n')} }`; }
    case 16: { const f = 'f' + uid++, p = 'l' + uid++, q = 'l' + uid++; const o = vars, sv = [loops, labels, inGen, inAsync]; vars = vars.concat(p, q); loops = 0; labels = []; const g = r() < .35; inGen = g; inAsync = false; const b = block(d - 1); [loops, labels, inGen, inAsync] = sv; vars = o; return `function${g ? '*' : ''} ${f}(${p}, ${q} = ${ex(0)}${r() < .3 ? ', ...rest' : ''}) ${b}\nL(${g ? `[...${f}(1, 2)]` : `${f}(${ex(0)}${r() < .5 ? ', ' + ex(0) : ''})`});`; }
    case 17: { const f = 'l' + uid++; const o = vars; vars = vars.concat(f); loops++; const b = block(d - 1); loops--; vars = o; return `{ const fs = []; for (let ${f} = 0; ${f} < 3; ${f}++) { fs.push(() => ${f}); ${r() < .4 ? f + '++;' : ''} } L(fs.map(x => x())); }`; }
    case 19: case 20: { const f = 'f' + uid++, p = 'l' + uid++; const o = vars, sv = [loops, labels, inGen, inAsync]; vars = vars.concat(p); loops = 0; labels = []; inGen = false; inAsync = true; const b = block(d - 1) ; [loops, labels, inGen, inAsync] = sv; vars = o; return `async function ${f}(${p}) ${b}\n${f}(${ex(0)}).then(x => L('ok', x), e => L('no', E(e)));${inAsync && r() < .5 ? ` L(await ${f}(3));` : ''}`; }
    case 21: { const f = 'f' + uid++, i = 'k' + uid++; const o = vars, sv = [loops, labels, inGen, inAsync]; loops = 0; labels = []; inGen = false; inAsync = true; const a = block(d - 1), c = block(d - 1); loops++; vars = vars.concat(i); const b = block(d - 1); loops--; [loops, labels, inGen, inAsync] = sv; vars = o; return `async function* ${f}() { ${a} yield 1; try { yield ${ex(0)}; yield Promise.resolve(3); } finally ${c} }\n(async () => { for await (const ${i} of ${pick([f + '()', f + '()', '[1, Promise.resolve(2)]', 'It(2)'])}) ${b} })().then(x => L('ok', x), e => L('no', E(e)));`; }
    case 22: { const g = [inGen, inAsync]; inGen = inAsync = false; const b = ex(1); [inGen, inAsync] = g; return `later(() => { try { L('t', ${b}); } catch (e) { L('te', E(e)); } });`; }
    case 23: { const a = 'z' + uid++; if (false) return `${a}: { ${block(d - 1)} if (${ex(1)}) break ${a}; ${block(d - 1)} }`; }
    case 18: return `class Q${uid} extends ${pick(['K', 'Object', 'K'])} { ${pick(['constructor(...a) { super(...a); this.w = 1; }', '', 'constructor() { super(3); }'])} ${pick(['get x() { return ' + ex(0) + '; }', 'm() { return [super.m?.(), 1]; }', 'static st = ' + ex(0) + ';', '[' + ex(0) + ']() { return 1; }', 'static { L(this.name.length > 1); }'])} f1 = ${ex(0)}; }\nL(new Q${uid++}(2));`;
    default: return `L(${ex(3)});`;
  }
}
// Timers have no delay, and the next program begins when none is left: nothing depends on the clock.
console.log(`var waiting = 0, later = f => { waiting++; setTimeout(() => { waiting--; f(); }, 0); }; var steps = 0, out = 0; Error.prototype.toString = function () { return this.name; }; const E = e => e instanceof Error ? e.name : S(e);
const S = (v, d = 0) => { const t = typeof v; if (t == 'string') return JSON.stringify(v); if (t == 'number') return Object.is(v, -0) ? '-0' : String(v); if (t == 'function') return 'function'; if (v == null || t != 'object') return String(v); if (d > 3) return '...';
  if (Array.isArray(v)) { let o = []; for (let i = 0; i < v.length && i < 20; i++) o.push(S(v[i], d + 1)); return v.constructor.name + '[' + o.join(',') + ']'; } if (v instanceof Error) return v.name; if (typeof v.next == 'function') return 'iter'; let k = Object.keys(v); return (v.constructor?.name ?? '') + '{' + k.slice(0, 20).map(k => k + ':' + S(v[k], d + 1)).join(',') + '}'; };
const L = (...a) => { if (++out < 400) console.log(' ', a.map(x => S(x)).join(' ')); return a[0]; };
const C = (f, x) => typeof f == 'function' ? f(x) : [f, x];
function* G(n) { try { for (let i = 0; i < n; i++) yield i * 2; } finally { L('G ends'); } return 'r'; }
const It = n => ({ [Symbol.iterator]() { let i = 0; return { next: () => ({ value: i, done: i++ >= n }), return() { L('closed'); return { done: true }; } }; } });
class K { #z = 1; x = 5; static st = 's'; constructor(a) { this.y = a; } m() { return this.#z++ + this.x; } n(k) { return k > 0 ? this.n(k - 1) : this.y; } get g() { return this.#z; } set g(v) { L('set', v); } s() { return super.toString(); } h(...a) { return a.length; } static t() { return this.st; } }
var g0 = 1, O;
function run(n, gen, arg, body) { steps = 0; out = 0; g0 = 1; O = { p: 1, q: [2], f(x) { return [this === O, x]; }, get get() { return 'got'; } }; console.log('== ' + n);
  try { const f = new Function('l_a', 'l_b', 'l_c', gen ? 'return (function* () { ' + body + '\\n })();' : body);
    if (gen) { const it = f(arg, 2); for (let i = 0; i < 9; i++) { const x = i == 5 ? it.return(8) : i == 3 ? it.throw(new Error('in')) : it.next(i); L(x.value, x.done); } } else L(f(arg, 2));
  } catch (e) { L('!', E(e)); } }
const T = (s, ...v) => [s.length, s.raw[s.length - 1], ...v]; const P = o => new Proxy(Object(o), { get(t, k, r) { if (typeof k == 'string') L('get', k); return Reflect.get(t, k, r); }, has(t, k) { L('has', String(k)); return k in t; }, set(t, k, v) { L('set', String(k)); t[k] = v; return true; }, ownKeys(t) { L('keys'); return Reflect.ownKeys(t); }, deleteProperty(t, k) { L('del', String(k)); return delete t[k]; } }); const AW = f => { try { f().then(x => L('ok', x), e => L('no', E(e))); } catch (e) { L('!!'); } return 'aw'; };
Object.assign(globalThis, { T, P, AW,  L, S, C, G, It, K, E }); globalThis.O = O; globalThis.steps = 0; const Q = [];`);
for (let i = 0; i < N; i++) {
  vars = ['g0', 'O', 'l_a', 'l_b']; loops = 0; labels = []; const k = ri(4); inGen = k == 1; inAsync = false;
  const n = 3 + ri(5); const t = []; 
  for (let j = 0; j < n; j++) t.push(st(3));
  const body = t.join('\n');
  console.log(`Q.push([${i}, ${k == 1}, ${ob(lit())}, ${JSON.stringify((r() < .3 ? '"use strict"; ' : '') + body)}]);`);
}
console.log(`(function next() { if (waiting) return void setTimeout(next, 0); if (!Q.length) return; run(...Q.shift()); setTimeout(next, 0); })();`);
