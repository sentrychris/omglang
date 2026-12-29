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

// Numbers from text: rounded once, whatever the radix, and with the white space
// of Unicode around them.
const texts = ["187072233087722615645249550354466043759173979602944", "0x53e1c3003b5b2a80", "0x20000000000001", "0x20000000000003",
    "0x200000000000010000000001", "0b1" + "0".repeat(1023), "0b1" + "0".repeat(1024), "0o7777777777777777777777", "0x", "0xg", "0b2", "-0x10",
    "9007199254740993", "9007199254740993.0000000000000000000000001", "\u00a012\ufeff", "\u20281\u2029", "\u16802\u205f", "\u30003\u202f",
    "\u20004\u200a", "\u200b5", "6\u200b", "\u180e7", "\u0085 8", "00012", "1e1000", "-1e-1000", "zz", "123_4", " ", ""];
for (const t of texts) {
    const all = [Number(t), parseFloat(t), Math.fround(t), t | 0];
    for (const r of [undefined, 2, 3, 7, 10, 16, 32, 35, 36]) all.push(parseInt(t, r));
    console.log(all.join(" "));
}
