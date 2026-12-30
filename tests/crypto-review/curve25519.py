# r.py SEED COUNT: questions for app.omg about Curve25519 and RSA. Answers from OpenSSL (through `cryptography`) and plain Python.
import random, sys, hashlib
from cryptography.hazmat.primitives.asymmetric import x25519, ed25519
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicNumbers
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2])
out = []
def ask(*w): out.append(' '.join(w[:-1]) + '=' + w[-1])
p = 2**255-19; L = 2**252+27742317777372353535851937790883648493; d = -121665*pow(121666, -1, p) % p
def ladder(k, u):
    k = int.from_bytes(k, 'little') & ~7 & (2**255-1) | 2**254; u = int.from_bytes(u, 'little') % 2**255 % p
    x2, z2, x3, z3 = 1, 0, u, 1
    for t in range(254, -1, -1):
        b = k >> t & 1
        if b: x2, x3, z2, z3 = x3, x2, z3, z2
        A = x2+z2; B = x2-z2; AA = A*A; BB = B*B; E = AA-BB; DA = (x3-z3)*A; CB = (x3+z3)*B
        x3 = (DA+CB)**2 % p; z3 = u*(DA-CB)**2 % p; x2 = AA*BB % p; z2 = E*(AA+121665*E) % p
        if b: x2, x3, z2, z3 = x3, x2, z3, z2
    return (x2*pow(z2, p-2, p) % p).to_bytes(32, 'little')
def eadd(a, b):
    k = d*a[0]*b[0]*a[1]*b[1] % p
    return (a[0]*b[1]+a[1]*b[0])*pow(1+k, -1, p) % p, (a[1]*b[1]+a[0]*b[0])*pow(1-k, -1, p) % p
def emul(k, a):
    o = (0, 1)
    while k:
        if k & 1: o = eadd(o, a)
        a = eadd(a, a); k >>= 1
    return o
def enc(a): return (a[1] | (a[0] & 1) << 255).to_bytes(32, 'little')
def dec(b):
    y = int.from_bytes(b, 'little'); s = y >> 255; y &= 2**255-1
    if y >= p: return None
    u = (y*y-1) % p; v = (d*y*y+1) % p; x2 = u*pow(v, -1, p) % p; x = pow(x2, (p+3)//8, p)
    if (x*x-x2) % p: x = x*pow(2, (p-1)//4, p) % p
    if (x*x-x2) % p or (x == 0 and s): return None
    return (x if x & 1 == s else p-x) % p, y
def everify(pub, m, sig):
    if len(pub) != 32 or len(sig) != 64: return False
    A = dec(pub); s = int.from_bytes(sig[32:], 'little')
    if A is None or s >= L: return False
    k = int.from_bytes(hashlib.sha512(sig[:32]+pub+m).digest(), 'little') % L
    return enc(eadd(emul(s, B), emul(k, ((p-A[0]) % p, A[1])))) == sig[:32]
B = dec((4*pow(5, -1, p) % p).to_bytes(32, 'little')); assert emul(L, B) == (0, 1)
# the points of small order
T8 = None
y = 2
while T8 is None:
    q = dec(y.to_bytes(32, 'little')); y += 1
    if q:
        t = emul(L, q)
        if emul(4, t) != (0, 1): T8 = t
small = [emul(i, T8) for i in range(8)]
X = [0, 1, 325606250916557431795983626356110631294008115727848805560023387167927233504, 39382357235489614581723060781553021112529911719440698176882885853963445705823, p-1, p, p+1, 2**255-1, 9, 2, p+9 if p+9 < 2**255 else 9]
def sec(n=32): return R.choice([R.randbytes(n)]*4 + [bytes(n), b'\xff'*n, bytes([1])+bytes(n-1), bytes(R.choice([0, 255]) for _ in range(n)), bytes(n-1)+bytes([128])])
for _ in range(N):
    k = sec(); u = R.choice([R.randbytes(32)]*3 + [(v + R.choice([0, 0, 2**255])).to_bytes(32, 'little') for v in X])
    ask('x', '-', k.hex(), u.hex(), ladder(k, u).hex())
    if any(ladder(k, u)): assert x25519.X25519PrivateKey.from_private_bytes(k).exchange(x25519.X25519PublicKey.from_public_bytes(u)) == ladder(k, u)
    ask('xp', '-', k.hex(), x25519.X25519PrivateKey.from_private_bytes(k).public_key().public_bytes_raw().hex())
    seed = sec(); m = R.randbytes(R.choice([0, 1, 31, 32, 63, 64, 111, 112, 200, 1000])); key = ed25519.Ed25519PrivateKey.from_private_bytes(seed); pub = key.public_key().public_bytes_raw(); sig = key.sign(m)
    ask('edp', '-', seed.hex(), pub.hex()); ask('eds', '-', seed.hex(), m.hex(), sig.hex()); ask('edv', '-', pub.hex(), m.hex(), sig.hex(), '1')
    s = int.from_bytes(sig[32:], 'little'); r = sig[:32]
    flip = lambda b: (lambda i: b[:i] + bytes([b[i] ^ 1 << R.randrange(8)]) + b[i+1:])(R.randrange(len(b)))
    for a, b, c in [(pub, m, r+(s+L).to_bytes(32, 'little')), (pub, m, flip(sig)), (flip(pub), m, sig), (pub, m+b'x', sig), (pub, m, sig[:-1]), (pub, m, sig+b'\0'), (pub[:-1], m, sig), (pub, m, b''),
                    (pub, m, r+(s ^ 1 << 255).to_bytes(32, 'little')), (pub, m, r+bytes(32)), (R.choice([v.to_bytes(32, 'little') for v in [0, 1, p-1, p, p+1, 2**255-1, 2**255, 2**255+1, 2**256-1, 2**255+p-1]]), m, sig)]:
        ask('edv', '-', a.hex(), b.hex(), c.hex(), '1' if everify(a, b, c) else '0')
    # keys and halves of small order, and mixed ones: what the equation without the factor 8 says
    A = R.choice(small + [eadd(dec(pub), R.choice(small))]); W = R.choice(small + [emul(R.randrange(L), B)]); a = enc(A); w = enc(W)
    s = R.choice([0, 0, 1, R.randrange(L)])
    for w in [enc(q) for q in small] if s == 0 else [w]:
        c = w + s.to_bytes(32, 'little'); ask('edv', '-', a.hex(), m.hex(), c.hex(), '1' if everify(a, m, c) else '0')
print('\n'.join(out))
