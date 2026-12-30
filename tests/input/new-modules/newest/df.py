import sys,json,subprocess,os,re
bad={}
def rep(k,*a):
    bad[k]=bad.get(k,0)+1
    if bad[k]<3: print(k,*map(repr,a))
def apply(a,u):
    al=re.findall(r'[^\n]*\n|[^\n]+$',a); out=[]; pos=0
    L=u.split('\n'); i=0
    if u=='' : return a
    i=2
    while i<len(L)-1:
        m=re.match(r'@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@$',L[i]); assert m,L[i]
        s=int(m[1]); n=int(m[2] or 1); s2=int(m[3]); n2=int(m[4] or 1)
        st=s if n==0 else s-1
        assert st>=pos
        out+=al[pos:st]; pos=st
        assert len(out)==(s2 if n2==0 else s2-1),(len(out),s2,n2)
        i+=1
        while n>0 or n2>0:
            l=L[i]; i+=1
            t=l[1:]+'\n'
            if i<len(L) and L[i]=='\\ No newline at end of file': t=t[:-1]; i+=1
            if l[0]==' ': assert al[pos]==t; out.append(t); pos+=1; n-=1; n2-=1
            elif l[0]=='-': assert al[pos]==t; pos+=1; n-=1
            elif l[0]=='+': out.append(t); n2-=1
            else: assert 0,l
    out+=al[pos:]
    return ''.join(out)
def lcs(a,b):
    p=[0]*(len(b)+1)
    for x in a:
        q=[0]
        for j,y in enumerate(b): q.append(p[j]+1 if x==y else max(p[j+1],q[j]))
        p=q
    return p[-1]
N=0
for line in open(sys.argv[1]):
    c=json.loads(line); N+=1
    for k in('u','u3'):
        try:
            if apply(c['a'],c[k])!=c['b']: rep(k,c['a'],c['b'],c[k])
        except (AssertionError,IndexError) as e: rep(k+'!',e,c['a'],c['b'],c['around'],c[k])
    for k in('c','c3'):
        o=n='';same=0
        for p in c[k]:
            t=''.join(p['items'])
            if p['kind']!='added':
                if p['old']!=len(o): rep('old',c)
                o+=t
            if p['kind']!='gone':
                if p['new']!=len(n): rep('new',c)
                n+=t
            if p['kind']=='same': same+=len(p['items'])
        if o!=c['a'] or n!=c['b']: rep(k+' content',c)
        if k=='c' and same!=lcs(c['a'],c['b']): rep('least',c['a'],c['b'])
print(N,bad)
