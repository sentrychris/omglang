// What built-in functions do not take, or look at in a certain order.
const T = (f) => { try { const v = f(); console.log(String(f).slice(6), "|", typeof v == "object" ? JSON.stringify(v) : Object.is(v, -0) ? "-0" : v); } catch (e) { console.log(String(f).slice(6), "|", e.name); } };
for (const t of ["01", "00", "-01", "-", "1.", ".5", "1.e3", "1e", "1e+", "+1", "0", "-0", "-0.0", "0e5", "1E+2", "1.5.2", "1-2", "0x1", "Infinity", "[1 2]", "[01]", "[-]", "1 ", "\u00a01", "123456789012345678901234567890"]) {
    let v; try { v = JSON.parse(t); v = Object.is(v, -0) ? "-0" : v; } catch (e) { v = e.name; }
    console.log(JSON.stringify(t), v);
}
T(() => Object.fromEntries("ab"));
T(() => Object.fromEntries([1, 2]));
T(() => Object.fromEntries([["a", 1], {0: "b", 1: 2}]));
T(() => Object.fromEntries(new Map([["x", 1]])));
T(() => parseInt("1e3", 4294967296));
T(() => parseInt("12", -Infinity));
T(() => parseInt("12", 4294967299));
T(() => parseInt("12", 37));
T(() => "abc".padEnd(2, Symbol()));
T(() => "abc".padEnd(5, Symbol()));
T(() => [].lastIndexOf(1, Symbol()));
T(() => [1].lastIndexOf(1, Symbol()));
T(() => String.raw({ raw: undefined }, 1));
T(() => String.raw({ raw: "abc" }, 1, 2));
T(() => Math.min(NaN, Symbol()));
