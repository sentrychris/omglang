# three.py FILE: conflicts (diff3) whose both sides change different lines of the same block, line by line; or words of a line
import re,sys,difflib
f=sys.argv[1]; s=open(f).read(); bad=0
def words(l): return re.findall(r'\s+|\w+|[^\w\s]',l)
def merge(o,a,b):
    # sequences o a b; returns merged or None
    def ops(x): return [(t,i1,i2,x[j1:j2]) for t,i1,i2,j1,j2 in difflib.SequenceMatcher(None,o,x,autojunk=False).get_opcodes() if t!='equal']
    A,B=ops(a),ops(b); al=[('a',)+q for q in A]+[('b',)+q for q in B]; al.sort(key=lambda q:(q[2],q[3]))
    out=[];p=0
    for k,(w,t,i,j,n) in enumerate(al):
        if i<p:
            if k and al[k-1][1:]==(t,i,j,n): continue
            return None
        if k and al[k-1][2:4]==(i,j)==(i,i): return None
        out+=o[p:i]+n; p=j
    return out+o[p:]
def one(m):
    global bad
    a,o,b=[x.splitlines(True) for x in m.groups()]
    r=merge(o,a,b)
    if r is None and len(a)==len(o)==len(b):
        r=[]
        for x,y,z in zip(o,a,b):
            q=merge(words(x),words(y),words(z))
            if q is None: r=None;break
            r.append(''.join(q))
    if r is None: bad+=1; return m.group(0)
    print(''.join(r),end=''); return ''.join(r)
s=re.sub(r'<<<<<<< [^\n]*\n(.*?)\|\|\|\|\|\|\| [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',one,s,flags=re.S)
open(f,'w').write(s); print('left:',bad); sys.exit(bad>0)
