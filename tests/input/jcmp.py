import sys,json,math
def bad(x): raise ValueError('const')
def same(a,b):
    if type(a)!=type(b):
        return isinstance(a,(int,float)) and isinstance(b,(int,float)) and not isinstance(a,bool) and not isinstance(b,bool) and float(a)==float(b) and abs(a)>=2**63
    if isinstance(a,list): return len(a)==len(b) and all(same(x,y) for x,y in zip(a,b))
    if isinstance(a,dict): return list(a)==list(b) and all(same(a[k],b[k]) for k in a)
    return a==b
def surr(v):
    if isinstance(v,str): return any(0xd800<=ord(c)<0xe000 for c in v)
    if isinstance(v,list): return any(map(surr,v))
    if isinstance(v,dict): return any(surr(k) or surr(x) for k,x in v.items())
    return False
def inf(v):
    if isinstance(v,float): return math.isinf(v)
    if isinstance(v,list): return any(map(inf,v))
    if isinstance(v,dict): return any(map(inf,v.values()))
    return False
def depth(b):
    d=m=0
    for c in b:
        if c in b'[{': d+=1; m=max(m,d)
        elif c in b']}': d-=1
    return m
n=ok=nu=bo=0
for l,r in zip(open(sys.argv[1]),open(sys.argv[2])):
    b=bytes.fromhex(l); r=r.rstrip('\n'); n+=1
    try: t=b.decode()
    except UnicodeDecodeError:
        nu+=1
        if not r.startswith('E') and len(sys.argv)<4: print('UTF8',b[:200],r[:200])
        continue
    if t.startswith('\ufeff'): t=t[1:]; bo+=1
    try: v=json.loads(t,parse_constant=bad); e=None
    except (ValueError,RecursionError) as x: e=x
    if e is None and (surr(v) or inf(v) or depth(b)>128):
        if not r.startswith('E'): print('LAX',b[:200],r[:200])
        continue
    if (e is not None)!=r.startswith('E'):
        print('DIFF',b[:200],'py:',e,'omg:',r[:200]); continue
    if e is None:
        x,y=[json.loads(bytes.fromhex(q).decode()) for q in r.split(' ')]
        ok+=1
        if not same(v,x) or not same(v,y): print('VALUE',b[:300],x)
print(n,'cases',ok,'valid',nu,'no utf-8',bo,'with bom')
