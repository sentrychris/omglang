#!/usr/bin/env python3
# Writes chances.txt: distributions, their way back and Bessel functions at random places, worked
# out by mpmath with 40 digits (pip install mpmath). As expected.txt, value <tab> formula.
import os, random
from mpmath import mp, mpf, quad, exp, log, sqrt, pi, erfc, erfinv, gammainc, betainc, besselj, bessely, besseli, besselk, gamma, beta, binomial, loggamma, findroot, nsum

mp.dps = 40
random.seed(20261229)
out = []
def put(text, x): out.append((mp.nstr(mpf(x), 17, min_fixed=-5, max_fixed=16), text))
def u(a, b, d=4): return round(random.uniform(a, b), d)
def f(x): return mpf(repr(x))
def normal(z): return erfc(-z / sqrt(2)) / 2
def lower(a, x): return gammainc(a, 0, x, regularized=True)
def upper(a, x): return gammainc(a, x, regularized=True)
def ibeta(a, b, x): return betainc(a, b, 0, x, regularized=True)
def back(fn, p, low, high):
    # bisection with all digits
    low, high = mpf(low), mpf(high)
    while fn(high) < p: high *= 2
    for i in range(140):
        m = (low + high) / 2
        if fn(m) < p: low = m
        else: high = m
    return (low + high) / 2

for i in range(12):
    z = u(-9, 9); put(f"NORM.S.DIST({z},TRUE)", normal(f(z)))
    z = u(-30, -9); put(f"NORM.S.DIST({z},TRUE)", normal(f(z)))
    m, s = u(-5, 5), u(0.1, 4); x = u(m - 3 * s, m + 3 * s)
    put(f"NORM.DIST({x},{m},{s},FALSE)", exp(-((f(x) - f(m)) / f(s)) ** 2 / 2) / f(s) / sqrt(2 * pi))
    p = random.choice([u(0.0001, 0.9999), u(1e-9, 1e-5, 12)]); put(f"NORM.S.INV({p})", sqrt(2) * erfinv(2 * f(p) - 1))
    x = u(-3, 3); put(f"ERF({x})", 1 - erfc(f(x)))
    x = u(0, 20); put(f"ERFC({x})", erfc(f(x)))
    x = u(0.01, 170); put(f"GAMMA({x})", gamma(f(x)))
    x = u(-20, 0) + 0.00001; put(f"GAMMA({x})", gamma(f(x)))
    x = random.choice([u(0.01, 20), u(20, 100000)]); put(f"GAMMALN({x})", loggamma(f(x)).real)
    a, b = random.choice([u(0.1, 3), u(3, 300)]), u(0.2, 5); x = u(0.01, 2.2) * a * b
    x = round(x, 6)
    put(f"GAMMA.DIST({x},{a},{b},TRUE)", lower(f(a), f(x) / f(b)))
    put(f"GAMMA.DIST({x},{a},{b},FALSE)", (f(x) / f(b)) ** (f(a) - 1) * exp(-f(x) / f(b)) / gamma(f(a)) / f(b))
    p = u(0.001, 0.999); put(f"GAMMA.INV({p},{a},{b})", back(lambda t: lower(f(a), t), f(p), 0, 1) * f(b))
    n = random.randint(1, 200); x = u(0.01, 2.5) * n; x = round(x, 5)
    put(f"CHISQ.DIST({x},{n},TRUE)", lower(mpf(n) / 2, f(x) / 2))
    put(f"CHISQ.DIST.RT({x},{n})", upper(mpf(n) / 2, f(x) / 2))
    put(f"CHISQ.INV.RT({p},{n})", 2 * back(lambda t: 1 - upper(mpf(n) / 2, t), 1 - f(p), 0, 1))
    n = random.choice([1, 2, 3, 7, 30, 1000]); x = u(-6, 6)
    both = ibeta(mpf(n) / 2, mpf(1) / 2, n / (n + f(x) ** 2))
    put(f"T.DIST({x},{n},TRUE)", 1 - both / 2 if x > 0 else both / 2)
    put(f"T.DIST({x},{n},FALSE)", gamma(mpf(n + 1) / 2) / gamma(mpf(n) / 2) / sqrt(n * pi) * (1 + f(x) ** 2 / n) ** (-mpf(n + 1) / 2))
    put(f"T.DIST.2T({abs(x)},{n})", both)
    put(f"T.INV.2T({p},{n})", back(lambda t: 1 - ibeta(mpf(n) / 2, mpf(1) / 2, n / (n + t * t)), 1 - f(p), 0, 1))
    a, b = random.choice([u(0.2, 3), u(3, 200)]), random.choice([u(0.2, 3), u(3, 200)]); x = u(0.001, 0.999)
    put(f"BETA.DIST({x},{a},{b},TRUE)", ibeta(f(a), f(b), f(x)))
    put(f"BETA.DIST({x},{a},{b},FALSE)", f(x) ** (f(a) - 1) * (1 - f(x)) ** (f(b) - 1) / beta(f(a), f(b)))
    put(f"BETA.INV({p},{a},{b})", back(lambda t: ibeta(f(a), f(b), t), f(p), 0, 1))
    d1, d2 = random.randint(1, 60), random.randint(1, 60); x = u(0.01, 6)
    put(f"F.DIST.RT({x},{d1},{d2})", ibeta(mpf(d2) / 2, mpf(d1) / 2, d2 / (d2 + d1 * f(x))))
    put(f"F.DIST({x},{d1},{d2},TRUE)", ibeta(mpf(d1) / 2, mpf(d2) / 2, d1 * f(x) / (d2 + d1 * f(x))))
    put(f"F.DIST({x},{d1},{d2},FALSE)", sqrt((d1 * f(x)) ** d1 * mpf(d2) ** d2 / (d1 * f(x) + d2) ** (d1 + d2)) / f(x) / beta(mpf(d1) / 2, mpf(d2) / 2))
    n = random.choice([10, 100, 5000]); pp = u(0.01, 0.99); k = max(0, min(n, int(n * pp + random.uniform(-2, 2) * (n * pp * (1 - pp)) ** 0.5)))
    put(f"BINOM.DIST({k},{n},{pp},FALSE)", binomial(n, k) * f(pp) ** k * (1 - f(pp)) ** (n - k))
    put(f"BINOM.DIST({k},{n},{pp},TRUE)", ibeta(n - k, k + 1, 1 - f(pp)) if k < n else 1)
    m = random.choice([u(0.1, 10), u(10, 2000)]); k = max(0, int(m + random.uniform(-3, 3) * m ** 0.5))
    put(f"POISSON.DIST({k},{m},FALSE)", f(m) ** k * exp(-f(m)) / gamma(k + 1))
    put(f"POISSON.DIST({k},{m},TRUE)", upper(k + 1, f(m)))
    r = random.randint(1, 50); k = random.randint(0, 80)
    put(f"NEGBINOM.DIST({k},{r},{pp},FALSE)", binomial(k + r - 1, r - 1) * f(pp) ** r * (1 - f(pp)) ** k)
    all = random.randint(20, 3000); good = random.randint(1, all - 1); n = random.randint(1, all // 2); k = min(good, n, max(0, n - all + good, int(n * good / all + random.uniform(-2, 2))))
    put(f"HYPGEOM.DIST({k},{n},{good},{all},FALSE)", binomial(good, k) * binomial(all - good, n - k) / binomial(all, n))
    n = random.randint(0, 12); x = random.choice([u(0.01, 3), u(3, 30), u(30, 400)])
    put(f"BESSELJ({x},{n})", besselj(n, f(x)))
    put(f"BESSELY({x},{n})", bessely(n, f(x)))
    put(f"BESSELI({x},{n})", besseli(n, f(x)))
    put(f"BESSELK({x},{n})", besselk(n, f(x)))
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "chances.txt"), "w") as h:
    for x, text in out: h.write(x + "\t" + text + "\n")
print(len(out), "formulas")
