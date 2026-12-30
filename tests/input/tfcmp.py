import sys,json,math,tomllib,datetime,collections
def un(v):
    if isinstance(v,dict):
        if 'i' in v: return int(v['i'])
        if 'f' in v: return float(v['f'])
        return {k:un(x) for k,x in v['d'].items()}
    if isinstance(v,list): return [un(x) for x in v]
    return v
def same(a,b):
    if type(a)!=type(b): return False
    if isinstance(a,float): return a==b or (a!=a and b!=b)
    if isinstance(a,dict): return set(a)==set(b) and all(same(a[k],b[k]) for k in a)
    if isinstance(a,list): return len(a)==len(b) and all(same(x,y) for x,y in zip(a,b))
    return a==b
def odd(v):
    if isinstance(v,int) and not isinstance(v,bool): return not -2**63<=v<2**63
    if isinstance(v,(datetime.date,datetime.time)): return True
    if isinstance(v,dict): return any(map(odd,v.values()))
    if isinstance(v,list): return any(map(odd,v))
    return False
n=ok=0; c=collections.Counter()
for l,r in zip(open(sys.argv[1]),open(sys.argv[2])):
    b=bytes.fromhex(l); r=r.rstrip('\n'); n+=1
    try: t=b.decode()
    except UnicodeDecodeError: continue
    try: v=tomllib.loads(t); e=None
    except (ValueError,RecursionError) as x: e=x
    if r.startswith('X'): print('BACK',b,r); continue
    if r.startswith('E'):
        m=bytes.fromhex(r[1:]).decode('utf-8','replace')
        if e is None and not odd(v): print('REFUSES',b,m)
        if not m.startswith('ValueError: toml.parse (line '): print('KIND',b,m)
        c[m.split('): ')[1][:28]]+=1
        continue
    if e is not None or odd(v): print('ACCEPTS',b,e); continue
    ok+=1
    a,s,z=[bytes.fromhex(q).decode() for q in r.split(' ')]
    if not same(v,un(json.loads(a))): print('VALUE',b,a)
    try: w=tomllib.loads(s)
    except ValueError as x: print('WRITES',b,s,x); continue
    if not same(v,w) or not same(v,un(json.loads(z))): print('BACK',b,s)
print(n,'cases',ok,'valid')
if '-v' in sys.argv: print(c)
