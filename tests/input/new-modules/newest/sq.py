import sqlite3,sys
c=sqlite3.connect(sys.argv[1]); n=b=0
def sh(v):
    if v is None: return 'n'
    if isinstance(v,bytes): return 'b'+v.hex()
    if isinstance(v,str): return 's'+v.encode().hex()
    if isinstance(v,float): return ('f',v)
    return 'i%d'%v
for row,line in zip(c.execute('select * from t order by id'),open(sys.argv[1]+'.txt')):
    w=line.rstrip('\n').split(' '); n+=1
    for v,x in zip(row,w):
        s=sh(v)
        ok = float(x[1:])==v if isinstance(s,tuple) and x[0]=='f' else s==x
        if not ok:
            b+=1
            if b<5: print(s,x)
print(n,b,c.execute('pragma integrity_check').fetchone())
