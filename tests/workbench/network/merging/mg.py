import re,sys
def ours(p):
    s=open(p).read()
    s=re.sub(r'<<<<<<< [^\n]*\n(.*?)(?:\|\|\|\|\|\|\| [^\n]*\n.*?)?=======\n.*?>>>>>>> [^\n]*\n',r'\1',s,flags=re.S)
    open(p,'w').write(s); return s
def both(p):
    s=open(p).read()
    s=re.sub(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',r'\1\2',s,flags=re.S)
    open(p,'w').write(s); return s
def put(p,pairs,how=ours):
    s=how(p)
    for a,b in pairs:
        assert s.count(a)==1,(p,a[:80],s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
def every(p,a,b):
    s=open(p).read(); n=s.count(a); s=s.replace(a,b); open(p,'w').write(s); return n
def put(p,pairs,how=ours):
    s=how(p)
    for a,b in pairs:
        n=s.count(a)
        if n!=1: print('NOT',p,n,a[:90]); continue
        s=s.replace(a,b)
    open(p,'w').write(s)
