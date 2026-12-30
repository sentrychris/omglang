# ec.py SEED COUNT: questions for app.omg about curves, answered by plain Python (affine, no shortcuts)
import random, sys, hmac, hashlib
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2])
C = {
 'p256': (2**256-2**224+2**192+2**96-1, 0xffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551, 0x5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b, (0x6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296, 0x4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5), 256),
 'p384': (2**384-2**128-2**96+2**32-1, 0xffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973, 0xb3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef, (0xaa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7, 0x3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f), 384),
 'p521': (2**521-1, 0x01fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffa51868783bf2f966b7fcc0148f709a5d03bb5c9b8899c47aebb6fb71e91386409, 0x0051953eb9618e1c9a1f929a21a0b68540eea2da725b99b315f3b8b489918ef109e156193951ec7e937b1652c0bd3bb1bf073573df883d2c34f1ef451fd46b503f00, (0x00c6858e06b70404e9cd9e3ecb662395b4429c648139053fb521f828af606b4d3dbaa14b5e77efe75928fe1dc127a2ffa8de3348b3c1856a429bf97e7e31c2e5bd66, 0x011839296a789a3bc0045c8a5fb42c7d1bd998f54449579b446817afbd17273e662c97ee72995ef42640c550b9013fad0761353c7086a272c24088be94769fd16650), 521)}
def add(c, a, b):
    p = c[0]
    if a is None: return b
    if b is None: return a
    if a[0] == b[0]:
        if (a[1]+b[1]) % p == 0: return None
        l = (3*a[0]*a[0]-3)*pow(2*a[1], -1, p) % p
    else: l = (b[1]-a[1])*pow(b[0]-a[0], -1, p) % p
    x = (l*l-a[0]-b[0]) % p
    return x, (l*(a[0]-x)-a[1]) % p
def mul(c, k, a):
    out = None
    while k:
        if k & 1: out = add(c, out, a)
        a = add(c, a, a); k >>= 1
    return out
def on(c, x, y): return 0 <= x < c[0] and 0 <= y < c[0] and (x**3-3*x+c[2]-y*y) % c[0] == 0
def scalar(c, name):
    n, bits = c[1], c[4]
    r = R.randrange(9)
    if r < 3: return R.randrange(1, n)
    if r == 3: return R.choice([1, 2, 3, 15, 16, 17, 31, 32, 255, 256, n-1, n-2, n-3, n-15, n-16, n-17, (n-1)//2, (n+1)//2, n//2+2, n//3, n//16])
    if r == 4: return 2**R.randrange(bits-1) or 1
    if r == 5: return max(1, (2**R.randrange(1, bits) - 2**R.randrange(0, 8)) % n)
    if r == 6: # rows of zero and full digits
        return max(1, int(''.join(R.choice(['0', '0', 'f', '1', '8']) for _ in range(bits//4)), 16) % n)
    if r == 7: return R.randrange(1, 2**R.randrange(1, 70))
    s = (bits+15)//16   # what the comb adds in one column
    v = sum(1 << (s*j + R.randrange(s)) for j in range(16) if R.random() < .5) % n
    return v or 1
def bits2int(c, b):
    v = int.from_bytes(b, 'big'); l = 8*len(b)
    return v >> (l-c[4]) if l > c[4] else v
def nonce(c, d, dig):
    size = (c[4]+7)//8; n = c[1]
    seed = d.to_bytes(size, 'big') + (bits2int(c, dig) % n).to_bytes(size, 'big')
    H = lambda k, m: hmac.new(k, m, hashlib.sha256).digest()
    v = b'\1'*32; k = b'\0'*32
    k = H(k, v+b'\0'+seed); v = H(k, v); k = H(k, v+b'\1'+seed); v = H(k, v)
    while True:
        t = b''
        while 8*len(t) < c[4]: v = H(k, v); t += v
        q = bits2int(c, t)
        if 1 <= q < n: yield q
        k = H(k, v+b'\0'); v = H(k, v)
def sign(c, d, dig):
    for k in nonce(c, d, dig):
        r = mul(c, k, c[3])[0] % c[1]
        s = pow(k, -1, c[1])*(bits2int(c, dig)+r*d) % c[1]
        if r and s: return r, s
def verify(c, q, dig, r, s):
    n = c[1]
    if not (0 < r < n and 0 < s < n): return False
    w = pow(s, -1, n)
    a = add(c, mul(c, bits2int(c, dig)*w % n, c[3]), mul(c, r*w % n, q))
    return a is not None and a[0] % n == r
for c in C.values(): assert on(c, *c[3]) and mul(c, c[1], c[3]) is None and c[1].bit_length() == c[4] == c[0].bit_length()
out = []
def ask(*w):
    out.append(' '.join(w[:-1]) + '=' + w[-1])
for _ in range(N):
    name = R.choice(list(C)); c = C[name]; p, n, b, G, bits = c; size = (bits+7)//8
    f = lambda v: v.to_bytes(size, 'big').hex()
    pt = lambda a: '04' + f(a[0]) + f(a[1])
    d = scalar(c, name); Q = mul(c, scalar(c, name), G); D = mul(c, d, G)
    ask('pub', name, f(d), pt(D))
    ask('ecdh', name, f(d), pt(Q), f(mul(c, d, Q)[0]))
    # secrets that are none
    ask(R.choice(['pub', 'pub', 'ecdh', 'sign']), name, f(R.choice([0, n, n+1, 2**(8*size)-1, 2**bits-1])), pt(Q), 'E')
    ask('ecdh', name, R.choice([f(d)[2:], '00'+f(d), '']) , pt(Q), 'E')
    # points that are none
    x, y = Q
    bad = R.choice(['04'+f(x)+f((y+1) % p), '04'+f(y)+f(x), '04'+f(0)+f(0), '00', '', '02'+f(x), '03'+f(x), '06'+f(x)+f(y), '07'+f(x)+f(y), '05'+f(x)+f(y),
        '00'+f(x)+f(y), pt(Q)[:-2], pt(Q)+'00', '04'+f(p)+f(y), '04'+f(x)+f(p), '04'+f(2**(8*size)-1)*2, '04'+f(p)+f(p)] +
        [('04'+f(x+p)+f(y)) for _ in range(9) if x+p < 2**(8*size)] + [('04'+f(x)+f(y+p)) for _ in range(9) if y+p < 2**(8*size)])
    ask('ecdh', name, f(d), bad, 'E'); ask('isp', name, bad, '0'); ask('isp', name, pt(Q), '1')
    # x where nothing is, and points with a small x, which is on the curve only sometimes
    xs = R.randrange(40); rhs = (xs**3-3*xs+b) % p
    ys = pow(rhs, (p+1)//4, p)
    ask('isp', name, '04'+f(xs)+f(ys), '1' if ys*ys % p == rhs else '0')
    if ys*ys % p == rhs: ask('ecdh', name, f(d), '04'+f(xs)+f(ys), f(mul(c, d, (xs, ys))[0]))
    # signatures
    dig = R.randbytes(R.choice([20, 32, 48, 64, size, size, size+1, 2*size, 0, 1])) if R.random() < .8 else R.choice([bytes(size), b'\xff'*size, n.to_bytes(size, 'big'), (n-1).to_bytes(size, 'big'), b''])
    r, s = sign(c, d, dig)
    ask('sign', name, f(d), dig.hex(), f(r)+f(s)); ask('signx', name, f(d), dig.hex(), '1')
    ask('ver', name, pt(D), dig.hex(), f(r)+f(s), '1'); ask('ver', name, pt(D), dig.hex(), f(r)+f(n-s), '1')
    r2, s2 = R.choice([(0, s), (r, 0), (n, s), (r, n), (r+n, s), (r, s+n), (n-r, s), (s, r), (1, 1), (r, n-1), (n-1, n-1), (r ^ 1, s), (r, s ^ 1), (0, 0)])
    if max(r2, s2) < 2**(8*size): ask('ver', name, pt(D), dig.hex(), f(r2)+f(s2), '1' if verify(c, D, dig, r2, s2) else '0')
    ask('ver', name, pt(D), dig.hex(), R.choice([(f(r)+f(s))[2:], f(r)+f(s)+'00', '', f(r)]), '0'); ask('ver', name, bad, dig.hex(), f(r)+f(s), '0')
    ask('ver', name, pt(Q), dig.hex(), f(r)+f(s), '1' if verify(c, Q, dig, r, s) else '0')
    # both halves of the sum on purpose: e G / s = +- r Q / s, nothing at all, and only one of them
    k = scalar(c, name); T = mul(c, k, G); rr = T[0] % n
    # Q := q G with r q = e  -> both the same, so x of the sum is that of 2 (e/s) G; choose s so that it is k G
    e = scalar(c, name)
    if rr:
        dd = lambda v: v.to_bytes(size, 'big') if bits % 8 == 0 else (v << (8*size-bits)).to_bytes(size, 'big')
        q = e*pow(rr, -1, n) % n; qq = mul(c, q, G); ss = 2*e*pow(k, -1, n) % n
        ask('ver', name, pt(qq), dd(e).hex(), f(rr)+f(ss), '1' if verify(c, qq, dd(e), rr, ss) else '0'); assert verify(c, qq, dd(e), rr, ss)
        qq = mul(c, n-q, G); ask('ver', name, pt(qq), dd(e).hex(), f(rr)+f(ss), '0'); assert not verify(c, qq, dd(e), rr, ss)
        # e = 0
        q = scalar(c, name); qq = mul(c, q, G); ss = rr*q*pow(k, -1, n) % n
        ask('ver', name, pt(qq), dd(0).hex(), f(rr)+f(ss), '1' if verify(c, qq, dd(0), rr, ss) else '0'); assert verify(c, qq, dd(0), rr, ss)
print('\n'.join(out))
