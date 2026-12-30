import subprocess,sys,re,collections,os
T=sys.argv[1]; a,b=int(sys.argv[2]),int(sys.argv[3]); os.makedirs('/tmp/w/cs/k',exist_ok=True); os.system('cp /tmp/w/cs/zoo.omg /tmp/w/cs/k/')
n=c=0
for s in range(a,b):
    t=subprocess.run(['python3','/tmp/w/cs/gen.py',str(s)],capture_output=True,text=True).stdout; p='/tmp/w/cs/k/p%d.omg'%s; open(p,'w').write(t)
    out=subprocess.run([T+'/omg','--check',p],capture_output=True,text=True); out=out.stdout+out.stderr
    L=t.split('\n'); where={}; cur=None
    for i,l in enumerate(L,1):
        m=re.match(r'proc ([me]\d+)\(x\)',l)
        if m: cur=m.group(1)
        elif l and not l.startswith(' ') and l!='}': cur=None
        where[i]=cur
    got=collections.defaultdict(collections.Counter)
    for m in re.finditer(r'(?m)^File "[^"]*", line (\d+): (.*)$',out): got[where[int(m.group(1))]][m.group(2)]+=1; c+=1
    n+=1; bad=False
    for k in range(12):
        x,y=got['m%d'%k],got['e%d'%k]
        if x!=y: bad=True; print(s,k,'only match:',dict(x-y),'only if:',dict(y-x))
    if not bad: os.remove(p)
print(n,'programs',c,'complaints')
