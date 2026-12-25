// Assignments to super.x, names written with escapes, spaces that are no
// ASCII, comments of old pages, numbers with a 0 in front.
var a = 1;　var b =a;
console.log(a, b, "x y", typeof \u{61}, \u{62});
/* c
*/ --> gone
var \u{64}ef = 5; console.log(def, d\u0065f, 010 + 1);
class A { set x(v) { this.y = v } get z() { return 4 } }
class B extends A { m() { super.x = 1; const r = [this.y]; super.x += 1; r.push(String(this.y)); [super.x] = [7]; r.push(this.y, super.z, super["w"] ??= 3, this.w); return r.join() } }
console.log(new B().m());
l: while (1) { while (1) { break l } }
