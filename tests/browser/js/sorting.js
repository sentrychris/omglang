// sort() with all kinds of functions, also those that are no order at all: what
// comes out and which two were asked about, in their turn.
let s = 5; const r = n => { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) % n; };
const cmps = [(a, b) => a > b, (a, b) => a < b, (a, b) => a - b, (a, b) => b - a, () => 0, () => 1, () => -1, (a, b) => a % 7 - b % 7, (a, b) => a % 3 > b % 3, (a, b) => NaN, (a, b) => String(a - b), undefined];
for (const n of [0, 1, 2, 3, 5, 9, 20, 40, 63, 64, 65, 100, 150, 300, 1000]) for (const c of cmps) {
  const a = Array.from({ length: n }, () => r(200)); const log = [];
  a.sort(c && ((x, y) => { log.push(x, y); return c(x, y); })); let h = 0; for (const x of a) h = (Math.imul(h, 31) + x) >>> 0; let g = 0; if (n < 64) for (const x of log) g = (Math.imul(g, 31) + x) >>> 0;
  console.log(n, cmps.indexOf(c), h, n < 64 ? log.length : '', g, a.slice(0, 5).join());
}
console.log([3, undefined, 1, undefined, 'b', null].sort().map(String).join(), [3, undefined, 1].sort((a, b) => a - b).map(String).join());
const o = []; ['b', 'a', { toString() { o.push('t'); return 'aa'; } }].sort(); console.log(o.join());
