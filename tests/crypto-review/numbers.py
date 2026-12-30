# gen.py SEED COUNT: random and hostile numbers for _omg_numbers, with what Python makes of them
import random, sys
R = random.Random(int(sys.argv[1])); N = int(sys.argv[2])
P = [2**255-19, 2**252+27742317777372353535851937790883648493, 2**256-2**224+2**192+2**96-1,
     0xffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551, 2**384-2**128-2**96+2**32-1,
     0xffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973, 2**521-1,
     0x01fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffa51868783bf2f966b7fcc0148f709a5d03bb5c9b8899c47aebb6fb71e91386409]
E = [0, 1, 2, 2**64-1, 2**64-2, 2**63, 2**63-1, 2**32, 2**32-1, 2**64-2**32]
def limbs(k):
    return sum((R.choice(E) if R.random() < .8 else R.getrandbits(64)) << (64*i) for i in range(k))
def modulus(k):
    c = R.randrange(10)
    if c < 2: n = R.getrandbits(64*k)
    elif c < 5: n = limbs(k)
    elif c == 5: n = 2**(64*k) - R.choice([1, 3, 5, 2**32+1, 2**64+1])
    elif c == 6: n = 2**(64*k-1) + R.choice([1, 3, -1, -3])
    elif c == 7: n = R.choice([3, 5, 7, 2**32-1, 2**64-1, 2**64+1, 2**(64*k-64)+1, 2**(64*k-64)-1, R.getrandbits(R.randrange(2, 64*k))])
    else:
        f = [p for p in P if p.bit_length() <= 64*k]
        n = R.choice(f)
    n |= 1
    return n if n > 1 else 3
def value(n, k):
    c = R.randrange(8)
    if c < 3: return R.randrange(n)
    if c == 3: return limbs(k)
    if c == 4: return R.choice([0, 1, 2, n-1, n-2, n >> 1, (n >> 1)+1, n, 2**(64*k)-1]) % 2**(64*k)
    if c == 5: return limbs(k) % n
    if c == 6: return pow(2, 64*k, n)
    return (n - R.choice([1, 2, 3, 2**32, 2**64])) % n
for _ in range(N):
    k = R.choice([4]*6 + [6]*3 + [9]*3 + [8]*2 + [12, 16, 16, 20, 32]) if R.random() < .97 else R.choice([64, 128, 60, 124])
    n = modulus(k); C = 21; size = 8*k
    reg = [pow(2, 64*k, n), 1 % n] + [0]*(C-2)
    first = [value(n, k) for _ in range(2, C)]
    for i, v in enumerate(first): reg[i+2] = v % n
    steps = bytearray()
    for _ in range(R.choice([1, 5, 40])):
        op = R.choice([0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 5, 6]); d = R.randrange(2, C); a = R.randrange(C); b = R.randrange(C)
        if op == 1: b = R.choice([1, 1, 2, 3, 7]); reg[d] = pow(reg[a], 2**b, n)
        elif op == 0: reg[d] = reg[a]*reg[b] % n
        elif op == 2: reg[d] = (reg[a]+reg[b]) % n
        elif op == 3: reg[d] = (reg[a]-reg[b]) % n
        elif op == 4:
            a = R.randrange(2, C); b = R.randrange(2)
            if b: reg[d], reg[a] = reg[a], reg[d]
        elif op == 5: a = R.randrange(0, C-16+1); b = R.randrange(16); reg[d] = reg[a+b]
        else: b = R.randrange(2); reg[d] = reg[a] if b else reg[d]
        steps += bytes([op, d, a, b])
    h = lambda v: v.to_bytes(size, 'little').hex()
    print(h(n) + '|' + ''.join(h(v) for v in first) + '|' + steps.hex() + '|' + ''.join(h(v) for v in reg))
