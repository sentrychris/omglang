import re,sys
sys.setrecursionlimit(10000)
def go(p):
    s=open(p).read(); P={}
    for m in re.finditer(r'^proc (\w+)\(.*?\) \{(.*?)^\}',s,re.M|re.S): P[m[1]]=re.sub(r'#.*','',m[2])
    for m in re.finditer(r'^proc (\w+)\([^\n]*\) \{ (.*) \}$',s,re.M): P[m[1]]=m[2]
    G={n:{c for c in re.findall(r'\b(\w+)\(',b) if c in P} for n,b in P.items()}
    idx={};low={};st=[];on=set();out=[]
    def f(v):
        idx[v]=low[v]=len(idx); st.append(v); on.add(v)
        for w in G[v]:
            if w not in idx: f(w); low[v]=min(low[v],low[w])
            elif w in on: low[v]=min(low[v],idx[w])
        if low[v]==idx[v]:
            c=[]
            while 1:
                w=st.pop(); on.discard(w); c.append(w)
                if w==v: break
            if len(c)>1 or v in G[v]: out.append(c)
    for v in G:
        if v not in idx: f(v)
    return out,G
for p in sys.argv[1:]:
    o,G=go(p)
    for c in o: print(p.split('/')[-3:],len(c),sorted(c)[:60])
o,G=go(sys.argv[-1])
for c in o:
    S=set(c)
    for v in sorted(c): print(v,'->',sorted(G[v]&S))
