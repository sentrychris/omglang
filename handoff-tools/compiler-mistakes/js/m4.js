const P = {}; for (let i = -40; i < 40; i++) P[i] = Number("1e" + i); let s = 99; const r = () => (s = (s * 16807) % 2147483647) / 2147483647;
const S = [0, -0, 1, -1, Infinity, -Infinity, 1e-300, 1e300, NaN, 2.5, -3, 4];
for (const x of S) for (const y of S) { console.log('atan2', x, y, Math.atan2(x, y)); console.log('pow', x, y, x ** y); console.log('hypot', x, y, Math.hypot(x, y)); console.log('max', x, y, Math.max(x, y)); console.log('min', x, y, Math.min(x, y)); console.log('rem', x, y, x % y); }
for (let i = 0; i < 3000; i++) { const x = r() * P[Math.floor(r() * 6 - 3)], y = (r() - .5) * P[Math.floor(r() * 3)]; console.log('pow', x, y, x ** y); console.log('hypot', x, y, Math.hypot(x, y)); console.log('atan2', y, x - 1, Math.atan2(y, x - 1)); }
