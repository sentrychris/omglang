import sys, json, shlex, textwrap, subprocess, re
def osa(a,b):
    d=[[0]*(len(b)+1) for _ in range(len(a)+1)]
    for i in range(len(a)+1): d[i][0]=i
    for j in range(len(b)+1): d[0][j]=j
    for i in range(1,len(a)+1):
        for j in range(1,len(b)+1):
            d[i][j]=min(d[i-1][j]+1,d[i][j-1]+1,d[i-1][j-1]+(a[i-1]!=b[j-1]))
            if i>1 and j>1 and a[i-1]==b[j-2] and a[i-2]==b[j-1]: d[i][j]=min(d[i][j],d[i-2][j-2]+1)
    return d[-1][-1]
def ded(s):
    ls=re.findall(r'[^\n]*\n|[^\n]+$',s)
    m=None
    for l in ls:
        if not l.strip(' \t\r\n') and l.strip(' \t') in ('','\n','\r\n'): continue
        k=re.match(r'[ \t]*',l).group()
        if m is None: m=k
        else:
            n=0
            while n<len(m) and n<len(k) and m[n]==k[n]: n+=1
            m=m[:n]
    o=''
    for l in ls:
        if l.strip(' \t') in ('','\n','\r\n'): o+=l.strip(' \t')
        else: o+=l[len(m):]
    return o
bad={}
def rep(k,*a):
    bad[k]=bad.get(k,0)+1
    if bad[k]<4: print(k,*map(repr,a))
sh=[]
N=0
for line in open(sys.argv[1]):
    c=json.loads(line); N+=1
    if c['back']!=c['words']: rep('roundtrip',c['words'],c['line'],c['back'])
    if osa(*c['ds'])!=c['dist']: rep('dist',c)
    if ded(c['m'])!=c['d']: rep('dedent',c['m'],c['d'],ded(c['m']))
    if '\r' not in c['m'] and textwrap.dedent(c['m'])!=c['d']: rep('textwrap',c['m'],c['d'],textwrap.dedent(c['m']))
    ab,ba,bc,ac=c['n']
    if ab!=-ba: rep('anti',c['x'])
    if ab<=0 and bc<=0 and ac>0 or ab>=0 and bc>=0 and ac<0 or ab<0 and bc<=0 and ac==0: rep('trans',c['x'],c['n'])
    if ab==0 and c['x'][0]!=c['x'][1]: rep('eq',c['x'])
    s=c['s']
    if not re.search(r'[$`|~*#\r]|(^|\s)$^',s):
        try: w=shlex.split(s) 
        except ValueError: w='E'
        if w!=c['w']: rep('shlex',s,c['w'],w)
    sh.append(c)
    
# real sh
for c in sh[:1500]:
    p=subprocess.run(['sh','-c',"printf '%s\\0' "+c['line']],capture_output=True)
    got=p.stdout.decode().split('\0')[:-1]
    if got!=c['words']: rep('sh',c['words'],c['line'],got,p.stderr)
print(N,bad)
