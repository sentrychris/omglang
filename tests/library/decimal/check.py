# Calculates the lines of random.omg again with Python's decimal, and prints what is different.
import decimal, sys
from decimal import Decimal

ways = dict(half_even="ROUND_HALF_EVEN", half_up="ROUND_HALF_UP", half_down="ROUND_HALF_DOWN", up="ROUND_UP",
            down="ROUND_DOWN", ceil="ROUND_CEILING", floor="ROUND_FLOOR")
exact = decimal.Context(prec=20000, Emax=decimal.MAX_EMAX, Emin=decimal.MIN_EMIN,
                        traps=[decimal.Inexact, decimal.InvalidOperation, decimal.DivisionByZero])
# Rounded this way it can be rounded once more, whatever way, as if it had been exact.
first = decimal.Context(prec=20000, rounding=decimal.ROUND_05UP, Emax=decimal.MAX_EMAX, Emin=decimal.MIN_EMIN)
second = decimal.Context(prec=20000, Emax=decimal.MAX_EMAX, Emin=decimal.MIN_EMIN)

def plain(x):
    text = format(x, "f")
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text

def rounded(x, places, way):
    return x.quantize(Decimal(1).scaleb(-places, second), rounding=ways[way], context=second)

def divided(a, b, places, way):
    # As many digits as the result has, and some more.
    first.prec = max(a.adjusted() - b.adjusted() + places, 0) + 40
    return rounded(first.divide(a, b), places, way)

def expected(operator, a, b, places, way):
    if operator == "+": return plain(exact.add(a, b))
    if operator == "-": return plain(exact.subtract(a, b))
    if operator == "*": return plain(exact.multiply(a, b))
    if operator == "/": return plain(divided(a, b, places, way))
    if operator == "//": return plain(divided(a, b, 0, "floor"))
    if operator == "%": return plain(exact.subtract(a, exact.multiply(b, divided(a, b, 0, "floor"))))
    if operator == "**":
        out = Decimal(1)
        for _ in range(places):
            out = exact.multiply(out, a)
        return plain(out)
    if operator == "round": return plain(rounded(a, places, way))
    if operator == "compare": return "[%s]" % ", ".join(str(x).lower() for x in (a < b, a <= b, a == b, a > b, a >= b))
    if operator == "fixed":
        text = format(rounded(a, places, "half_even"), ",f")
        return text[1:] if text[0] == "-" and not text.strip("-0.,") else text
    if operator == "read":
        text = plain(a)
        return "[%d, %d, %s]" % (len(text.partition(".")[2]), (a > 0) - (a < 0), text.lstrip("-"))
    if operator == "int":
        n = int(rounded(a, 0, way))
        return str(n) if -2**63 <= n < 2**63 else "too large"

count = wrong = 0
for line in sys.stdin:
    operator, a, b, places, way, out = line.rstrip("\r\n").split(" ", 5)
    count += 1
    right = expected(operator, Decimal(a), Decimal(b), int(places), way)
    if right != out:
        wrong += 1
        if wrong < 10:
            print(f"{operator} {a} {b} {places} {way}: {out}, and Python says {right}")
print(f"{count} lines, {wrong} wrong")
