// Math where the numbers are small, large, -0 or none. The last digits differ
// from engine to engine, so 14 are shown.
const say = v => Object.is(v, -0) ? "-0" : v !== v || !isFinite(v) || v === 0 ? String(v) : v.toPrecision(14);
const some = [0, -0, 1, -1, 0.5, -0.5, 1e-300, -1e-10, 0.00012, 0.2, 2.5, -7, 30, 69.4, 100, 710.2, -720, 1e10, Infinity, -Infinity, NaN];
for (const name of ["sin", "cos", "tan", "asin", "acos", "atan", "sinh", "cosh", "tanh", "asinh", "acosh", "atanh", "exp", "expm1",
    "log", "log2", "log10", "log1p", "sqrt", "cbrt", "abs", "ceil", "floor", "round", "trunc", "sign", "fround"])
    console.log(name, some.map(x => say(Math[name](x))).join(" "));
const pairs = [0, -0, 1, -1, 2.5, -3, 1e200, 1e-200, Infinity, -Infinity, NaN];
for (const [name, f] of Object.entries({ atan2: Math.atan2, pow: (a, b) => a ** b, hypot: Math.hypot, max: Math.max, min: Math.min, rest: (a, b) => a % b }))
    for (const a of pairs) console.log(name, say(a), pairs.map(b => say(f(a, b))).join(" "));
console.log([0.49999999999999994, -0.5, -2.5, 2.5, 4503599627370495.5, 4503599627370497, -0.2].map(x => say(Math.round(x))).join(" "));
console.log(say(Math.hypot()), say(Math.hypot(3, 4, 12)), say(Math.max()), say(Math.min()), say(Math.hypot(NaN, -Infinity)));
let heard = "";
Math.max(NaN, { valueOf() { heard += "a"; return 1; } }, { valueOf() { heard += "b"; return 1; } });
console.log(heard);
