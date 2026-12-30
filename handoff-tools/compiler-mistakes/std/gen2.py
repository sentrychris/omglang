import random,json,sys,tomllib,math,re,datetime as D,zoneinfo
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); out=[]
def ok(m,f,a,w): out.append(json.dumps({'m':m,'f':f,'a':a,'w':w},ensure_ascii=R.random()<.5))
def er(m,f,a,e): out.append(json.dumps({'m':m,'f':f,'a':a,'e':e},ensure_ascii=False))

def val(d=0):
    k=R.randrange(9 if d<4 else 6)
    return [lambda:None,lambda:R.random()<.5,lambda:R.choice([0,-1,R.randrange(-2**63,2**63),R.randrange(100)]),lambda:R.choice([0.5,-0.0,1e300,5e-324,1e17,1e16,123456789.125,R.uniform(-1e3,1e3),10**R.uniform(-320,308)]),lambda:st(),lambda:st(),lambda:[val(d+1) for _ in range(R.randrange(4))],lambda:{st():val(d+1) for _ in range(R.randrange(4))},lambda:{st():val(d+1) for _ in range(R.randrange(3))}][k]()
CH=['a','b','"','\\','\n','\t','é','😀','\0','\x1f','/','{','}','[',']',',',':',' ','\x7f','\u2028','#','=',"'",'\r']
def st(): return ''.join(R.choice(CH) for _ in range(R.randrange(6)))
class Bad(Exception): pass
def strict(t):
    def bad(x): raise Bad
    def num(x): 
        v=int(x); return v if -2**63<=v<2**63 else float(x)
    v=json.loads(t,parse_constant=bad,parse_int=num)
    def chk(x):
        if isinstance(x,str): x.encode()
        elif isinstance(x,list): [chk(i) for i in x]
        elif isinstance(x,dict): [(chk(k),chk(i)) for k,i in x.items()]
        elif isinstance(x,float) and math.isinf(x): raise OverflowError
    chk(v); return v
FR=['"',',','[',']','{','}',':','0','1','-','.','e','E','+','\\','u','\\u','d83d','dc00','\\ud83d\\ude00','null','true','tru','NaN','Infinity',' ','\t','\n','\x0c','\x00','01','1.','.5','1e5','-0','\ufeff','/','a']
for _ in range(N):
    v=val(); t=json.dumps(v,ensure_ascii=R.random()<.5,indent=R.choice([None,2])); ok('json','parse',[t],strict(t))
    tx=list(t)
    for _ in range(R.choice([1,1,2,3])):
        i=R.randrange(len(tx)+1); m=R.randrange(3)
        if m==0: tx.insert(i,R.choice(FR))
        elif m==1 and tx: del tx[min(i,len(tx)-1)]
        elif tx: tx[min(i,len(tx)-1)]=R.choice(FR)
    tx=''.join(tx)
    try: ok('json','parse',[tx],strict(tx))
    except OverflowError: pass
    except (Bad,ValueError): er('json','parse',[tx],'ValueError')
# toml
def key(): return R.choice(['a','b','c','d-1','"x y"',"'q'",'""','1','"\\u00e9"','é','a.b','a . c','"a".b.c','b."x"'])
def tval(d=0):
    k=R.randrange(20 if d<3 else 14)
    if k<4: return R.choice(['0','-0','+1','42','1_000','0x_1','0xFF','0o17','0b101','-0x1','01','1__0','_1','1_','9223372036854775807','-9223372036854775808','9223372036854775808','0xdead_beef'])
    if k<8: return R.choice(['1.5','-0.0','+1e5','1e5','1_0.0_1','1.','.5','1e','6.26e-34','1e+06','inf','-inf','nan','1.e5','3_141.5927','1e1_0','+nan'])
    if k<14: return R.choice(['true','false','True','"a\\tb"','"\\u00e9\\U0001F600"','"\\x41"','"\\e"',"'lit\\n'",'"""\nab\\\n   c"""','"""a""b"""',"'''\nx'y'''",'"""a\\"""b"""','""""q""""',"''''q''''",'"a\nb"','"\\q"','""','"""""a"""','"\\ud800"',"'''''","'a\tb'",'"é"','"""\nx\ny"""','"""a \\  \n\n b"""','"""a \\ b"""'])
    if k<17: return '['+R.choice(['',' ','\n','# c\n']).join([''])+R.choice([',',', ',' ,\n']).join(tval(d+1) for _ in range(R.randrange(4)))+R.choice(['',',','\n',' # c\n',',,'][:4 if R.random()<.9 else 5])+']'
    return '{'+R.choice([', ',','] if R.random()<.95 else [',\n']).join(key()+R.choice([' = ','='])+tval(d+1) for _ in range(R.randrange(3)))+R.choice(['','',' ',','])+'}'
for _ in range(N):
    L=[]
    for _ in range(R.randrange(1,6)):
        k=R.randrange(10)
        if k<6: L.append(key()+R.choice([' = ','=',' =\t'])+tval()+R.choice(['','',' # é','  ',' x'][:4 if R.random()<.95 else 5]))
        elif k<8: L.append('['+R.choice(['a','b','a.b','a.b.c',' a . "x y" ','""','c','a..b',''])+']'+R.choice(['',' # c']))
        else: L.append('[['+R.choice(['a','b','a.b','c','c.d'])+']]')
    t=R.choice(['\n','\n','\r\n']).join(L)+R.choice(['','\n','\r'][:2 if R.random()<.95 else 3])
    def big(v):
        if isinstance(v,bool): return
        if isinstance(v,int) and not -2**63<=v<2**63: raise ValueError
        if isinstance(v,float) and (v!=v or math.isinf(v)): raise OverflowError
        if isinstance(v,dict): [big(x) for x in v.values()]
        if isinstance(v,list): [big(x) for x in v]
    try: v=tomllib.loads(t); big(v); ok('toml','parse',[t],v)
    except OverflowError: pass
    except ValueError: er('toml','parse',[t],'ValueError')
print('\n'.join(out))
