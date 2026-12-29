// Numbers as text, with the digits that they really have. What is in the middle
// goes up, however small or large the number is.
const list = [0, -0, 1, -1.5, 1.25, 1.35, 2.5, 0.5, 1.005, 8.345, 99.99, 999.5, 123.456, 1e15, 9007199254740993, 1e21, 1e-7,
    0.000001, 0.00001, 1e300 / 7, 5e-324, 1.7976931348623157e308, 1e23, 1e-10, 0.1, -1e-7, 1 / 3, 4503599627370495.5, 1e19, 1e20];
for (const x of list) {
    const all = [String(x), x.toExponential()];
    for (const d of [0, 1, 2, 3, 17, 20, 60]) {
        all.push(x.toFixed(d), x.toExponential(d));
        if (d) all.push(x.toPrecision(d));
    }
    for (const r of [2, 3, 7, 16, 36]) all.push(x.toString(r));
    console.log(all.join(" "));
}
console.log((25).toPrecision(1), (35).toPrecision(1), (95).toPrecision(1), (0.95).toPrecision(1), (0.00000095).toPrecision(1), (1e21).toPrecision(22));
console.log((0.000123).toFixed(100), (0.5).toPrecision(100));
