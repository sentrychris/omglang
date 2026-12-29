// node written.js SEED N: a script that writes N random numbers in every way. For run.sh
let s = +process.argv[2]; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const dv = new DataView(new ArrayBuffer(8));
function num() {
  const k = Math.floor(r() * 9);
  if (k == 0) { dv.setUint32(0, Math.floor(r() * 4294967296)); dv.setUint32(4, Math.floor(r() * 4294967296)); const v = dv.getFloat64(0); return v === v && isFinite(v) ? v : 1; }
  if (k == 1) return Math.floor(r() * 100000) / 1000;
  if (k == 2) return Math.floor(r() * 4096) / 256;           // middles
  if (k == 3) return -Math.floor(r() * 1000) / 8;
  if (k == 4) return Math.pow(10, Math.floor(r() * 620) - 320);
  if (k == 5) return Math.floor(r() * 9007199254740992);
  if (k == 6) return r() * Math.pow(2, Math.floor(r() * 100) - 50);
  if (k == 7) return 10 ** Math.floor(r() * 25) - 10 ** -Math.floor(r() * 5);
  return r();
}
const f = [];
for (let i = 0; i < N; i++) f.push(num());
console.log('const T = t => { try { return t(); } catch (e) { return e.name; } };');
console.log('const F = [' + f.map(x => Object.is(x, -0) ? '-0' : String(x)).join(',') + '];');
console.log('const D = [' + f.map(() => Math.floor(r() < 0.9 ? r() * 22 : r() * 101)).join(',') + '];');
console.log('const R = [' + f.map(() => 2 + Math.floor(r() * 35)).join(',') + '];');
console.log(`F.forEach((x, i) => { const d = D[i]; console.log(x, String(x), d, T(() => x.toFixed(d)), T(() => x.toPrecision(d || 1)), T(() => x.toExponential(d)), x.toExponential(), R[i], x.toString(R[i])); });`);
