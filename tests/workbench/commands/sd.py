import subprocess,os,sys,random,shutil,tempfile,re
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); which=sys.argv[3]
show=int(sys.argv[4]) if len(sys.argv)>4 else 5
root=tempfile.mkdtemp(prefix='sd'); os.chdir(root)
names=['a','b c','it\'s','d1','d2','.h','é','x*y']
def mk(d,depth):
    for n in r.sample(names,r.randint(1,5)):
        p=d+'/'+n; k=r.random()
        if k<.3 and depth<3: os.mkdir(p); mk(p,depth+1)
        elif k<.7:
            with open(p,'wb') as f:
                if r.random()<.2: f.truncate(r.randint(0,10**7))
                else: f.write(b'x'*r.choice([0,1,100,5000,20000,r.randint(0,300000)]))
            files.append(p)
        elif k<.85 and files:
            try: os.link(r.choice(files if which!='du' else [f for f in files if os.path.dirname(f)==d] or [p+'?']),p)
            except OSError: pass
        elif k<.95: os.symlink(r.choice(['a','nowhere','../b c','.']),p)
        else: os.mkfifo(p)
files=[]
os.mkdir('t'); mk('t',0)
os.system('sync')
allp=[]
for a,b,c in os.walk('t'):
    for n in b+c: allp.append(os.path.join(a,n))
env={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8','TZ':'UTC'}
def run(exe,args):
    try: p=subprocess.run([exe]+args,capture_output=True,env=dict(env,**X),timeout=10)
    except subprocess.TimeoutExpired: return ('timeout',b'',b'')
    return p.returncode,p.stdout,p.stderr
bad=0
for i in range(N):
    X={}
    if which=='du':
        a=[]
        for _ in range(r.randint(0,4)):
            a+=r.choice([['-a'],['-a'],['-b'],['-c'],['-h'],['--si'],['-k'],['-m'],['-l'],['-S'],['-s'],['-L'],['-D'],['-P'],['-H'],['-x'],['-0'],['-BM'],['-B','10'],['-BkB'],['-B1K'],['--apparent-size'],['--inodes'],['-d',str(r.randint(0,3))],['-t',r.choice(['5000','-5000','1','10K','-1M'])],['--time'],['--time=ctime','--time-style=+%s'],['--time-style=full-iso'][:0],['--exclude='+r.choice(['a','d*','*/a','t/a','.*','é','t','[ab]*','b c'])]])
        a+=r.choice([[],['t'],['t'],[r.choice(allp)],[r.choice(allp),'t'],['t',r.choice(allp)],['nofile','t'],['t/','t/.']])
        if r.random()<.1: X={'BLOCK_SIZE':r.choice(['M','1000','si','x'])}
        g=run('/usr/bin/du',a); o=run('/tmp/ub/du',a)
        sep=b'\0' if '-0' in a else b'\n'
        f=lambda x:(x[0],sorted(x[1].split(sep)),b'nofile' in x[2])
    else:
        a=[]
        for _ in range(r.randint(0,1)): a+=r.choice([['-L'],['-t']])
        if r.random()<.85:
            fm=''
            for _ in range(r.randint(1,4)):
                fm+=r.choice(['',' ','|','x'])+'%'+r.choice(['','','','-','0','#','-0','+'])+r.choice(['','','5','12'])+r.choice(['','','','.2','.5'])+r.choice(list('aAbBdDfFghinNosrRtTuUGm')+['Hd','Ld','Hr','X','Y','Z','%'])
                if r.random()<.2: fm+=r.choice(['\\n','\\t','\\x41','\\101','\\\\','\\q','\\"'])
            fm=re.sub(r'%[-0#+]*[0-9]*(\.[0-9])([XYZ])',r'%\2',fm)
            a+=r.choice([['-c',fm],['--format='+fm],['--printf='+fm]])
            if r.random()<.1: a=['-f','-c',r.choice(['%n','%s','%b %a %f'.replace('%a %f','' ) ,'%T','%c','%S'])]
        a+=r.sample(allp+['/dev/null','nofile','/etc/passwd','/','/dev/shm'],r.randint(1,3))
        g=run('/usr/bin/stat',a); o=run('/tmp/ub/stat',a)
        def f(x):
            t=re.sub(rb'(:\d\d\.\d\d\d)\d{6}',rb'\1',x[1]) if len(x)>1 else b''
            t=re.sub(rb'Birth: .*',b'',t)
            if '-t' in a: t=re.sub(rb' \d+ (\d+)\n',rb' \1\n',t)
            return (x[0],t,bool(x[2].replace(b'warning',b'')))
    if f(g)!=f(o):
        bad+=1
        if bad<=show: print('---',i,a,X); print(' GNU ',f(g),g[2]); print(' ours',f(o),o[2])
print(which,N,'cases',bad,'differ'); shutil.rmtree(root)
