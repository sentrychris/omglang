import json,sys,shlex,textwrap,collections,functools,re,subprocess
c=collections.Counter()
def bad(k,*a):
    c['DIFF '+k]+=1
    if c['DIFF '+k]<=5: print(k,*[repr(x) for x in a])
def osa(a,b):
    d={}
    for i in range(len(a)+1):
        for j in range(len(b)+1):
            if not i or not j: d[i,j]=i+j; continue
            d[i,j]=min(d[i-1,j]+1,d[i,j-1]+1,d[i-1,j-1]+(a[i-1]!=b[j-1]))
            if i>1 and j>1 and a[i-1]==b[j-2] and a[i-2]==b[j-1]: d[i,j]=min(d[i,j],d[i-2,j-2]+1)
    return d[len(a),len(b)]
def lcs(a,b):
    p=[0]*(len(b)+1)
    for x in a:
        q=[0]
        for j,y in enumerate(b): q.append(max(p[j]+1 if x==y else 0,p[j+1],q[j]))
        p=q
    return p[-1]
def key(s): return [(0,int(t),'') if t.isdigit() else (1,0,t) for t in re.findall(r'[0-9]+|[^0-9]',s)]
for a,b in zip(open(sys.argv[1]),open(sys.argv[2])):
    k,x,y=json.loads(a); g=json.loads(b); c[k]+=1
    if k=='words':
        s=shlex.shlex(x,posix=True,punctuation_chars=False); s.whitespace_split=True; s.commenters=''
        try: w=list(s)
        except ValueError: w=None
        # shlex: in "..." only \" and \\ ; the shell has \$ and \` too
        if (w is None)!=isinstance(g,str) or w is not None and (g[0]!=w and '\\$' not in x or g[1]!=g[0] or g[2]!=None and shlex.split(g[2])!=g[0]): bad(k,x,w,g)
    elif k=='dedent':
        if isinstance(g,str): bad(k,x,g); continue
        w=textwrap.dedent(x)
        if g[0]!=w: bad('dedent',x,w,g[0])
        w=''.join(l if l in('\n','\r\n') else y+l for l in re.findall(r'[^\n]*\n|[^\n]+',x))
        if g[1]!=w: bad('indent',x,w,g[1])
    elif k=='dist':
        if g[0]!=osa(x,y): bad('dist',x,y,osa(x,y),g)
        if g[1]!=-g[2]: bad('natural',x,y,g)
    elif k=='diff':
        o=[];n=[];same=0
        for kind,i,j,items in g:
            if i!=len(o) or j!=len(n): bad('place',x,y,g)
            if kind!='added': o+=items
            if kind!='gone': n+=items
            if kind=='same': same+=len(items)
        if o!=x or n!=y or same!=lcs(x,y): bad('diff',x,y,g)
    else: 
        if isinstance(g,str): bad(k,x,g)
print(dict(c))
