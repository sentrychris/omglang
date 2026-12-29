// node read.js SEED N: a script that reads N random texts as numbers, in every way, and has them as literals. For run.sh
let s = +process.argv[2]; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const ri = n => Math.floor(r() * n), pick = a => a[ri(a.length)];
const digs = n => { let t = ''; for (let i = 0; i < n; i++) t += ri(10); return t; };
const dv = new DataView(new ArrayBuffer(8));
function one() {
  switch (ri(10)) {
    case 0: return digs(1 + ri(25));
    case 1: return digs(1 + ri(20)) + '.' + digs(ri(25));
    case 2: return pick(['', '-', '+']) + digs(ri(3)) + '.' + digs(1 + ri(20)) + pick(['e', 'E']) + pick(['', '-', '+']) + ri(330);
    case 3: return '0x' + ri(2 ** 31).toString(16) + ri(2 ** 31).toString(16).slice(ri(9));
    case 4: return pick(['0b', '0o', '0B', '0X', '0O']) + digs(ri(20)).replace(/[2-9]/g, '1');
    case 5: { dv.setUint32(0, ri(2 ** 31)); dv.setUint32(4, ri(2 ** 32)); const v = dv.getFloat64(0); return (v === v && isFinite(v) ? v : 1).toPrecision(1 + ri(40)); }
    case 6: { // the exact middle of two neighbours, and a little beside it
      const m = 2n ** 53n + BigInt(ri(2 ** 30)) * 2n + 1n; const k = ri(200); return (m * 2n ** BigInt(k)).toString() + pick(['', '.', '.0', '.0000000000000000000000000001']); }
    case 7: return pick([' ', '\\n', '\\t', '']) + digs(2) + pick(['', 'px', 'e', 'e+', '.', '..5', '_1', 'n', 'Infinity', ' ', ' 5']);
    case 8: return pick(['Infinity', '-Infinity', '+Infinity', 'infinity', 'NaN', '', ' ', '-', '+', '.', '-.', 'e5', '.e5', '5.e5', '-0', '0x', '0x-1', '-0x10', '1e1000', '-1e-1000', '1e99999999999999999999', '0.' + '0'.repeat(330) + '1e330', '00012', '08', '-00', '\\u00a012\\ufeff', '\\u20281']);
    default: return digs(5) + '.' + digs(60) + 'e-' + ri(300);
  }
}
const a = []; for (let i = 0; i < N; i++) a.push(one());
console.log('const A = [' + a.map(x => '"' + x + '"').join(',') + '];');
console.log(`A.forEach((x, i) => console.log(JSON.stringify(x), Number(x), parseFloat(x), parseInt(x), parseInt(x, 2 + i % 35), 1 / Number(x), Math.fround(Number(x)), Number(x) | 0, Number(x) >>> 0));`);
const lit = a.filter(x => /^\d*\.?\d+(e[-+]?\d+)?$/i.test(x) && !/^0\d/.test(x));
console.log('console.log(' + lit.join(', ') + ');');
