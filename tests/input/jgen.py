import random,sys,json,glob
seed,n=int(sys.argv[1]),int(sys.argv[2]); R=random.Random(seed)
corp=[open(l.strip(),'rb').read() for l in open('/tmp/w/jl.txt')]
corp=[c for c in corp if len(c)<3000]
tok=[b'{',b'}',b'[',b']',b',',b':',b'"',b'\\',b'\\u',b'\\ud800',b'\\udc00',b'\\n',b'true',b'false',b'null',b'nan',b'Infinity',b'0',b'-',b'.',b'e',b'E',b'+',b'1',b'9223372036854775807',b'9223372036854775808',b'-9223372036854775808',b'-9223372036854775809',b'1e308',b'1e309',b'5e-324',b'\t',b'\n',b'\r',b' ',b'\x0b',b'\x0c',b'\x00',b'\x1f',b'\x7f',b'\xc2\xa0',b'\xe2\x80\xa8',b'\xf0\x9f\x98\x80',b'"a"',b'"\\u0041"',b"'",b'/*',b'//',b'0x1',b'01',b'1.0e+05',b'\xef\xbb\xbf']
def val(d):
    k=R.randrange(9 if d<5 else 6)
    if k==0: return R.choice([None,True,False])
    if k==1: return R.choice([R.randrange(-10,10),R.randrange(-2**63,2**63),R.randrange(-2**70,2**70)])
    if k==2: return R.choice([R.random(),R.uniform(-1e300,1e300),R.random()*10**R.randrange(-320,300),float(R.randrange(-9,9))])
    if k<=5: return ''.join(R.choice(['a','"','\\','\n','\0','\x1f','é','€','😀','\u2028','/','\x7f','\b']) for _ in range(R.randrange(8)))
    if k==6: return [val(d+1) for _ in range(R.randrange(5))]
    return {val(9) if 0 else ''.join(R.choice('abé"\\') for _ in range(R.randrange(4))):val(d+1) for _ in range(R.randrange(5))}
for _ in range(n):
    k=R.randrange(4)
    if k==0: b=json.dumps(val(0),ensure_ascii=R.random()<.5,indent=R.choice([None,1])).encode()
    elif k==1: b=b''.join(R.choice(tok) for _ in range(R.randrange(1,12)))
    else:
        b=bytearray(R.choice(corp) if k==2 else json.dumps(val(0),ensure_ascii=R.random()<.5).encode())
        for _ in range(R.randrange(1,4)):
            i=R.randrange(len(b)+1); m=R.randrange(5)
            if m==0: b[i:i]=R.choice(tok)
            elif m==1: del b[i:i+R.randrange(1,5)]
            elif m==2: b[i:i+1]=bytes([R.randrange(256)])
            elif m==3: b=b[:i] or bytearray(b'0')
            else:
                j=R.randrange(len(b)+1); b[i:i]=b[j:j+R.randrange(1,9)]
        b=bytes(b)
    print(b.hex())
