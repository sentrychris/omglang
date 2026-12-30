# rs.py SEED COUNT: questions for app.omg about RSA
import random, sys, hashlib
from cryptography.hazmat.primitives.asymmetric import rsa, padding
from cryptography.hazmat.primitives import hashes
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2])
out = []
def ask(*w): out.append(' '.join(w[:-1]) + '=' + w[-1])
def prime(bits, top=True):
    while True:
        v = R.getrandbits(bits) | 1 | 1 << (bits-1) | (1 << (bits-2) if top and bits > 2 else 0)
        if all(v % q or v == q for q in (3, 5, 7, 11, 13, 17, 19, 23, 29, 31)) and pow(2, v-1, v) == 1 and pow(3, v-1, v) == 1: return v
H = lambda v, size=0: v.to_bytes(max(size, (v.bit_length()+7)//8, 1), 'big').hex()
heads = {'sha1': '3021300906052b0e03021a05000414', 'sha256': '3031300d060960864801650304020105000420', 'sha384': '3041300d060960864801650304020205000430', 'sha512': '3051300d060960864801650304020305000440'}
hs = {'sha1': hashes.SHA1, 'sha256': hashes.SHA256, 'sha384': hashes.SHA384, 'sha512': hashes.SHA512}
def mgf(name, seed, n):
    o = b''; i = 0
    while len(o) < n: o += hashlib.new(name, seed+i.to_bytes(4, 'big')).digest(); i += 1
    return o[:n]
def pss(name, dig, salt, bits, first=b'\x01', zero=0, trailer=0xbc, topbits=0, h2=None):
    size = (bits+6)//8; hsz = len(dig); z = size-hsz-len(salt)-2
    if z < 0: return None
    h = hashlib.new(name, bytes(8)+dig+salt).digest()
    db = bytearray(bytes(z)+first+salt)
    if zero and z: db[R.randrange(z)] ^= zero
    m = mgf(name, h, len(db)); db = bytearray(a ^ b for a, b in zip(db, m))
    db[0] &= 0xff >> (8*size-bits+1); db[0] |= topbits
    return bytes(db)+(h2 or h)+bytes([trailer])
for turn in range(N):
    c = R.randrange(6)
    if c < 3: bits = R.choice([1024, 1025, 1026, 1031, 1032, 1033, 1088, 1279, 1536, 2047, 2048]); a = (bits+1)//2
    elif c == 3: bits = R.randrange(1024, 1400); a = R.randrange(200, bits-200)
    else: bits = R.choice([10, 12, 16, 20, 33, 64, 65, 127, 128, 200, 256, 257, 300, 383, 384, 385, 511, 512, 513, 575, 576, 577, 640]); a = R.randrange(5, bits-4)
    while True:
        P = prime(a, a > 12); Q = prime(bits-a, bits-a > 12)
        if P != Q and (P*Q).bit_length() >= max(9, bits-1): break
    phi = (P-1)*(Q-1); n = P*Q; size = (n.bit_length()+7)//8
    while True:
        e = R.choice([3, 5, 17, 257, 65537, 65537, 65537, R.getrandbits(39) | 1, R.getrandbits(64) | 1, R.getrandbits(bits-3) | 1])
        try: d = pow(e, -1, phi)
        except ValueError: continue
        if e > 1: break
    z = R.choice([0, 0, 1, 9])   # zeros in front
    key = [H(n, size+z), H(e, z), H(P, (a+7)//8+z), H(Q, (bits-a+7)//8+z), H(d % (P-1), z), H(d % (Q-1), z), H(pow(Q, -1, P), z)]
    for m in [R.randrange(n), R.choice([0, 1, n-1, 2, n >> 1, P, Q, P*R.randrange(Q), Q*R.randrange(P), R.getrandbits(8)])]:
        ask('rs', '-', *key, H(m, R.choice([0, size, size+3])), H(pow(m, d, n), size))
        ask('ro', '-', key[0], key[1], H(m, size), H(pow(m, e, n), size))
    ask('rs', '-', *key, H(R.choice([n, n+1, 256**size-1, 256**size]), size), 'E')
    # keys that are none
    for _ in range(3):
        k = key[:]; i = R.randrange(1, 7)
        c = R.randrange(4)
        if c == 0: b = bytearray(bytes.fromhex(k[i])); b[R.randrange(len(b))] ^= 1 << R.randrange(8); k[i] = b.hex()
        elif c == 1: k[i] = H(R.choice([0, 1, 2]))
        elif c == 2: k[2], k[3] = k[3], k[2]
        else: k[5], k[4] = k[4], k[5]
        v = [int(x, 16) for x in k]
        m = R.randrange(2, n-1)
        good = v[2]*v[3] == n and v[1] and (v[1]*v[4]-1) % (v[2]-1) == 0 and (v[1]*v[5]-1) % (v[3]-1) == 0 and v[6]*v[3] % v[2] == 1 and v[4] < v[2] and v[5] < v[3] and v[6] < v[2]
        if good: ask('rs', '-', *k, H(m, size), H(pow(m, pow(v[1], -1, phi), n), size))
        elif v[4] % 2 == 0 and (P < 2**20 or Q < 2**20): pass    # so small that a wrong one may be right by chance
        elif min(P, Q) > 2**20: ask('rs', '-', *k, H(m, size), 'B')
    # numbers that are no primes, with n = p q all the same
    if min(P, Q) > 2**60:
        p1 = prime(30); p2 = prime(a-29); PP = p1*p2; nn = PP*Q
        try:
            dd = pow(e, -1, (p1-1)*(p2-1)*(Q-1)); mm = R.randrange(2, nn-1)
            ask('rs', '-', H(nn), key[1], H(PP), key[3], H(dd % (PP-1)), H(dd % (Q-1)), H(pow(Q, -1, PP)), H(mm), 'B')
        except ValueError: pass
    msg = R.randbytes(R.randrange(80)); name = R.choice(list(hs)); dig = hashlib.new(name, msg).digest()
    em = lambda t: H(pow(int.from_bytes(t, 'big'), d, n), size)
    T = bytes.fromhex(heads[name])+dig; fits = size >= len(T)+11
    good = b'\0\1'+b'\xff'*(size-len(T)-3)+b'\0'+T if fits else None
    ask('r1', name, *key, msg.hex(), em(good) if fits else 'E')
    if n.bit_length() < 1024 or e.bit_length() > 40:
        ask('v1', name, key[0], key[1], msg.hex(), H(1, size), 'E'); continue
    v1 = lambda s, w: ask('v1', name, key[0], key[1], msg.hex(), s, w)
    if fits:
        v1(em(good), '1')
        sk = rsa.RSAPrivateNumbers(P, Q, d, d % (P-1), d % (Q-1), pow(Q, -1, P), rsa.RSAPublicNumbers(e, n)) if P > Q else None
        s = int(em(good), 16)
        v1(H(n-s, size), '0'); v1(em(good)[2:], '0'); v1('00'+em(good), '0'); v1(em(good)+'00', '0'); v1('', '0')
        if s+n < 256**size: v1(H(s+n, size), '0')
        for t in [b'\0\1'+b'\xff'*8+b'\0'+T+R.randbytes(size-len(T)-11), b'\0\2'+good[2:], b'\0\0'+good[2:], good[:2]+b'\xfe'+good[3:], good[:-1]+bytes([good[-1] ^ 1]), b'\0\1'+b'\xff'*(size-len(dig)-3)+b'\0'+dig,
                  # without the word NULL, and lengths written longer than they have to be
                  (lambda w: b'\0\1'+b'\xff'*(size-len(w)-3)+b'\0'+w)(bytes([T[0], T[1]-2, T[2], T[3]-2])+T[4:4+T[3]-2]+T[4+T[3]:]),
                  (lambda w: b'\0\1'+b'\xff'*(size-len(w)-3)+b'\0'+w)(b'\x30\x81'+T[1:]) , b'\0\1'+b'\0'*(size-len(T)-3)+b'\0'+T, b'\0\1\0'+T+b'\xff'*(size-len(T)-3)]:
            if int.from_bytes(t, 'big') < n: v1(em(t), '0')
        for other in hs:
            if other != name and size >= 100+11: ask('v1', other, key[0], key[1], msg.hex(), em(good), '0')
    bl = n.bit_length(); sl = R.choice([len(dig), len(dig), 0, 1, 20, 40]); salt = R.randbytes(sl)
    t = pss(name, dig, salt, bl)
    ask('rp', name, *key, msg.hex(), salt.hex(), em(t) if t else 'E')
    vp = lambda s, w, l=sl: ask('vp', name, key[0], key[1], msg.hex(), s, str(l), w)
    if t:
        vp(em(t), '1'); vp(em(t), '0', sl+1); vp(em(t)[2:], '0'); vp(em(t)+'00', '0')
        if sl: vp(em(t), '0', sl-1)
        s = int(em(t), 16); vp(H(n-s, size), '0')
        for x in [pss(name, dig, salt, bl, first=b'\x02'), pss(name, dig, salt, bl, first=b'\0'), pss(name, dig, salt, bl, zero=1), pss(name, dig, salt, bl, trailer=0xcc), pss(name, dig, salt, bl, h2=R.randbytes(len(dig))), pss(name, bytes(len(dig)), salt, bl)]:
            if (x != t) and int.from_bytes(x, 'big') < n and not (x == t): vp(em(x), '0' if size-len(dig)-sl-2 > 1 or x[-1] != 0xbc or True else '0')
        unused = 8*((bl+6)//8)-bl+1
        for i in range(unused):
            x = pss(name, dig, salt, bl, topbits=0x80 >> i)
            if int.from_bytes(x, 'big') < n: vp(em(x), '0')
        if (bl+6)//8 < size:   # a byte more than the text has
            x = b'\1'+t
            if int.from_bytes(x, 'big') < n: vp(em(x), '0')
print('\n'.join(out))
