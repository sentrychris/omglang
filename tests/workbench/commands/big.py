import random,subprocess,sys,os,time
r=random.Random(int(sys.argv[1])); os.chdir('/dev/shm')
files=[l.strip() for l in os.popen('ls /home/user/omglang/src/*.omg /home/user/omglang/tools/*/*.omg /home/user/omglang/docs/*.md')]
T=[0,0]
for i in range(int(sys.argv[2])):
    n='bg%s'%sys.argv[1]
    f=r.choice(files); x=open(f).read().split('\n'); y=list(x)
    if r.random()<.2: y=open(r.choice(files)).read().split('\n')
    for _ in range(r.choice([1,5,30,200,800])):
        k=r.randrange(len(y)+1); m=r.random()
        if m<.3: del y[k:k+r.randint(1,9)]
        elif m<.6:
            j=r.randrange(len(x)); y[k:k]=x[j:j+r.randint(1,20)]
        elif m<.7:
            j=r.randrange(len(y)); b=y[j:j+30]; del y[j:j+30]; y[k:k]=b
        elif k<len(y): y[k]=y[k]+' x'
        if len(y)<2: y+=x[:9]
    open(n+'a','w').write('\n'.join(x)); open(n+'b','w').write('\n'.join(y))
    for o in (['-u'],['-d'],[],['-bB','-c']):
        t=time.time(); g=subprocess.run(['/usr/bin/diff',*o,'--label','a','--label','b',n+'a',n+'b'],capture_output=True); t1=time.time()
        q=subprocess.run(['/tmp/ub/diff',*o,'--label','a','--label','b',n+'a',n+'b'],capture_output=True); t2=time.time()
        T[0]+=t1-t; T[1]+=t2-t1
        if g.stdout!=q.stdout: print('differs',i,f,o,len(x),len(y),len(g.stdout),len(q.stdout),q.stderr[:200])
print('seconds',T)
