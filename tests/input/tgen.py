import random,sys
seed,n=int(sys.argv[1]),int(sys.argv[2]); R=random.Random(seed)
corp=[open(l.strip(),'rb').read() for l in open('/tmp/w/tl.txt')]
corp=[c for c in corp if 0<len(c)<600]
tok=[x.encode() for x in ['[',']','[[',']]','{','}','=',',','.','#','\n','\r\n','\r',' ','\t','"','"""',"'","'''",'\\','\\u0041','\\U0001F600','\\ud800','\\e','\\x41','a','b','a.b','"a"',"'a'",'""','1','-1','+1','0','00','1_0','_1','1__0','0x1F','0XF','0o7','0b1','0b2','1.','1.5','.5','1e5','1E+5','1.5e-3','1e','inf','-inf','nan','+nan','Inf','true','false','True','9223372036854775807','9223372036854775808','-9223372036854775808','é','😀','\0','\x7f','\x01','a = 1','[a]','[a.b]','[[a]]','[[a.b]]','a.b = 2','b = {}','b = []','a = {b = 1}','a = [{}]','[[1,2],["x"]]','[]','{}']]
def line():
    k=lambda:R.choice(['a','b','c','a.b','a.c','a.b.c','"a"','b.a',"'c'",'"d.e"','1'])
    v=lambda d=0:R.choice(['1','"x"','true','1.5',"'y'",'[]','{}','inf']) if d>2 or R.random()<.6 else R.choice(['['+', '.join(v(d+1) for _ in range(R.randrange(4)))+']','{'+', '.join(k()+' = '+v(d+1) for _ in range(R.randrange(4)))+'}'])
    return R.choice([lambda:'['+k()+']',lambda:'[['+k()+']]',lambda:k()+' = '+v(),lambda:k()+' = '+v()])()
for _ in range(n):
    m=R.randrange(5)
    if m==0: b=b''.join(R.choice(tok) for _ in range(R.randrange(1,12)))
    elif m<=2: b='\n'.join(line() for _ in range(R.randrange(1,7))).encode()
    else:
        b=bytearray(R.choice(corp))
        for _ in range(R.randrange(1,4)):
            i=R.randrange(len(b)+1); q=R.randrange(5)
            if q==0: b[i:i]=R.choice(tok)
            elif q==1: del b[i:i+R.randrange(1,5)]
            elif q==2: b[i:i+1]=bytes([R.randrange(256)])
            elif q==3: b=b[:i] or bytearray(b'a')
            else:
                j=R.randrange(len(b)+1); b[i:i]=b[j:j+R.randrange(1,20)]
        b=bytes(b)
    print(b.hex())
