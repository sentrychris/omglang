// node calls.js SEED N: a script of N random calls of the built-in objects, each with its answer. For run.sh
// What is not the same in every engine is left out.
let s = +process.argv[2]; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const ri = n => Math.floor(r() * n), pick = a => a[ri(a.length)];
const strs = ['""', '"a"', '"abc"', '"Hello, World"', '"aXbXc"', '"  x y "', '"ß"', '"ÀÉ"', '"12"', '"-0"', '"1e3"', '"a,b,,c"', '"\\n"', '"aaa"', '"日本語"', '"x\\u0301"', '"$1$&"', '"0x1F"', '"İ"', '"ς Σ"', '"ﬁ"'];
const nums = ['0', '-0', '1', '-1', '2', '3', '1.5', '-2.5', '0.1', '1e21', '1e-7', 'NaN', 'Infinity', '-Infinity', '255', '4294967296', '-2147483649', '9007199254740991', '100', '7'];
const other = ['undefined', 'null', 'true', 'false', '[]', '{}', '[1,2]', '[[1],[2,[3]]]', '({a:1})', '({valueOf(){return 3}})', '({toString(){return "t"}})', 'Symbol.iterator', '(x=>x)', '[undefined,null]', 'new Date(0)', '/b/g', 'new Set([1,2])', 'new Map([[1,2]])'];
const res = ['/a/', '/a/g', '/[a-c]+/g', '/(.)(.)/', '/(?<n>x)|b/', '/^\\s+|\\s+$/g', '/,/', '/(?:)/', '/(?:)/g', '/X/gi', '/(a)|(b)/g', '/\\b/g', '/./gu', '/$/gm', '/(?<=X)b/', '/a*?/g', '/\\W+/'];
const fns = ['x=>x', 'x=>x>1', '(a,b)=>a+b', '(a,b)=>a<b?-1:a>b?1:0', '(x,i)=>i', '()=>true', '()=>undefined', '(x)=>[x,x]', '(...a)=>a.length', 'String', 'Number', 'Boolean', 'x=>{throw new RangeError("no")}'];
const any = () => { const k = ri(10); return k < 4 ? pick(nums) : k < 7 ? pick(strs) : pick(other); };
const arr = () => { const n = ri(6); const k = ri(4); const a = []; for (let i = 0; i < n; i++) a.push(k == 0 ? pick(nums) : k == 1 ? pick(strs) : k == 2 ? ri(20) + '' : any()); return '[' + a.join(',') + ']'; };
const args = (g, n) => { const a = []; for (let i = 0; i < n; i++) a.push(g()); return a.join(','); };
const sm = 'charAt charCodeAt codePointAt at indexOf lastIndexOf includes startsWith endsWith slice substring substr repeat padStart padEnd trim trimStart trimEnd toUpperCase toLowerCase concat split normalize toString valueOf isWellFormed'.split(' ');
const am = 'at concat includes indexOf lastIndexOf join slice splice push unshift pop shift reverse flat fill copyWithin keys entries values toString toReversed toSpliced with'.split(' ');
const af = 'map filter find findIndex findLast findLastIndex some every reduce reduceRight flatMap forEach'.split(' ');
const mm = 'abs ceil floor round trunc sign sqrt max min clz32 imul fround hypot'.split(' ');
const om = 'keys values entries getOwnPropertyNames isFrozen isExtensible freeze fromEntries is assign getOwnPropertyDescriptors'.split(' ');
const ops = ['+', '-', '*', '/', '%', '**', '<', '<=', '>', '>=', '==', '===', '!=', '&', '|', '^', '<<', '>>', '>>>', '&&', '||', ','];
function one() {
  switch (ri(16)) {
    case 0: case 1: return `(${any()}) ${pick(ops)} (${any()})`;
    case 2: case 3: return `${pick(strs)}.${pick(sm)}(${args(any, ri(3))})`;
    case 4: return `${pick(strs)}.${pick(['replace', 'replaceAll'])}(${r() < .7 ? pick(res) : any()},${r() < .7 ? pick(strs) : pick(fns)})`;
    case 5: return `${pick(strs)}.${pick(['match', 'matchAll', 'search', 'split'])}(${r() < .85 ? pick(res) : any()}${r() < .2 ? ',' + any() : ''})`;
    case 6: case 7: return `${arr()}.${pick(am)}(${args(any, ri(4))})`;
    case 8: case 9: return `${arr()}.${pick(af)}(${pick(fns)}${r() < .4 ? ',' + any() : ''})`;
    case 10: if (r() < .3) return `[${args(() => pick(nums.filter(x => x != 'NaN')), ri(7))}].${pick(['sort','toSorted'])}(${pick(['','(a,b)=>a-b','(a,b)=>b-a','(a,b)=>a<b?-1:a>b?1:0','undefined'])})`; return `Math.${pick(mm)}(${args(any, 1 + ri(3))})`;
    case 11: return `Object.${pick(om)}(${args(any, 1 + ri(2))})`;
    case 12: return `JSON.stringify(${r() < .5 ? arr() : any()},${pick(['null', 'undefined', '["a"]', '(k,v)=>v', '(k,v)=>k?v:v'])},${pick(['0','1','2','"--"','""','20','"0123456789abc"','undefined','null','new Number(3)'])})`;
    case 13: return `JSON.parse(${pick(['"[1,2,{\\"a\\":null}]"', '"01"', '"1e3"', '"{\\"__proto__\\":1}"', '"\\"\\\\u0041\\""', '" [ ] "', '"{a:1}"', '"[1,]"', '"-0"', '"nul"', '"\\"\\t\\""'])}${r() < .4 ? ',' + pick(['(k,v)=>v', '(k,v)=>undefined', '(k,v)=>k+1']) : ''})`;
    case 14: return pick([`Number(${any()})`, `String(${any()})`, `Boolean(${any()})`, `parseInt(${any()},${any()})`, `parseFloat(${any()})`, `isNaN(${any()})`, `Number.isInteger(${any()})`, `typeof ${any()}`, `-(${any()})`, `~(${any()})`, `!(${any()})`, `+(${any()})`, `Array.from(${any()})`, `Array.of(${any()},${any()})`, `Array.isArray(${any()})`, `[...${any()}]`, `Array.from(${any()},${pick(fns)})`, `encodeURIComponent(${any()})`, `decodeURIComponent(${any()})`, `escape(${any()})`, `unescape(${any()})`, `String.fromCharCode(${any()},${any()})`, `String.raw({raw:${any()}},${any()})`, `Symbol(${any()}).toString()`, `Object(${any()})`]);
    default: return `(${pick(nums)}).${pick(['toString', 'toFixed', 'toPrecision', 'toExponential', 'valueOf'])}(${r() < .7 ? ri(40) : any()})`;
  }
}
console.log(`const S = (v, d = 0) => { const t = typeof v;
  if (t == 'string') return JSON.stringify(v); if (t == 'number') return Object.is(v, -0) ? '-0' : String(v); if (t == 'symbol') return v.toString(); if (t == 'function') return 'function'; if (v == null || t == 'boolean') return String(v);
  if (d > 4) return '...'; if (Array.isArray(v)) { let o = []; for (let i = 0; i < v.length && i < 40; i++) o.push(i in v ? S(v[i], d + 1) : '-'); let x = Object.keys(v).filter(k => !/^\\d+$/.test(k)).map(k => k + ':' + S(v[k], d + 1)); return '[' + o.concat(x).join(',') + ']#' + v.length; }
  if (v instanceof Date) return 'Date ' + +v; if (v instanceof RegExp) return String(v) + v.lastIndex; if (v instanceof Set) return 'Set' + S([...v], d + 1); if (v instanceof Map) return 'Map' + S([...v], d + 1); if (typeof v.next == 'function') return 'iter' + S([...v], d + 1);
  if (v instanceof String || v instanceof Number || v instanceof Boolean) return 'boxed ' + S(v.valueOf(), d + 1);
  return '{' + Reflect.ownKeys(v).map(k => String(k) + ':' + S(v[k], d + 1)).join(',') + '}'; };`);
console.log("const T = (n, f) => { let o; try { o = S(f()); } catch (e) { o = 'throws ' + (e && e.name); } console.log(n + ' ' + o); };");
for (let i = 0; i < N; i++) { const c = one(); console.log(`T(${i}, () => ${c.startsWith('{') ? '(' + c + ')' : c});`); }
