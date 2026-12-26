import random, subprocess, sys, os, tempfile, shutil
name=sys.argv[1]; seed=int(sys.argv[2]); n=int(sys.argv[3]); show=int(sys.argv[4]) if len(sys.argv)>4 else 5
ENV={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8','TZ':'UTC','HOME':'/tmp'}
r=random.Random(seed)
pick=r.choice
def words(alph,k): return ''.join(pick(alph) for _ in range(r.randint(0,k)))
def textf(lines=12,alph='ab  \tAB01-.é',w=8,nl=True,sep='\n'):
    ls=[words(alph,w) for _ in range(r.randint(0,lines))]
    t=sep.join(ls)
    if ls and (nl is True and r.random()<.85): t+=sep
    return t
def flags(s,p=.25): return ['-'+c for c in s if r.random()<p]
def maybe(p,f): return f() if r.random()<p else []
gens={}
def gen(f): gens[f.__name__.rstrip('_')]=f; return f
def fs(k=3,**kw): return {('f%d'%i):textf(**kw).encode() for i in range(k)}
@gen
def head():
    z=r.random()<.1
    files=fs(sep='\0' if z else '\n',lines=30)
    a=[]
    m=r.random()
    if m<.1: a=['-%d%s'%(r.randint(0,9),pick(['','c','q','v','l']))]
    elif m<.6: a=['-n',pick(['','-','+'][:2])+str(r.randint(0,30))]
    elif m<.9: a=['-c',pick(['','-'])+str(r.randint(0,100))]
    a+=flags('qv',.2)+(['-z'] if z else [])
    a+=r.sample(['f0','f1','f2','-','nofile'],r.randint(0,3))
    return a,files,textf(30).encode()
@gen
def tail():
    z=r.random()<.1
    files=fs(sep='\0' if z else '\n',lines=30)
    a=[]
    m=r.random()
    if m<.1: a=['-%d%s'%(r.randint(0,9),pick(['','c','l']))]
    elif m<.6: a=['-n',pick(['','-','+'])+str(r.randint(0,30))]
    elif m<.9: a=['-c',pick(['','-','+'])+str(r.randint(0,100))]
    if not(a and a[0][1:2].isdigit()): a+=flags('qv',.2)+(['-z'] if z else [])
    k=r.randint(0,3)
    if a and a[0][1:2].isdigit(): k=r.randint(0,1)
    a+=r.sample(['f0','f1','f2','-','nofile'],k)
    return a,files,textf(30).encode()
@gen
def uniq():
    files=fs(1,alph=pick(['ab','aA b','ab 1é']),w=pick([1,3,6]),lines=20)
    a=[]
    m=r.random()
    if m<.2: a=[pick(['--group','--group=prepend','--group=append','--group=both','--group=separate'])]
    elif m<.4: a=[pick(['-D','--all-repeated','--all-repeated=prepend','--all-repeated=separate','--all-repeated=none'])]
    else: a=flags('cdu',.3)
    a+=flags('i',.3)
    for o in 'fsw':
        if r.random()<.2: a+=['-'+o,str(r.randint(0,4))]
    a+=pick([[],['-'],['f0'],['f0','out']])
    return a,files,textf(20,alph='ab ',w=2).encode()
def rb(k): return bytes(r.randrange(256) for _ in range(r.randint(0,k)))
@gen
def wc():
    files=fs(3,alph='ab \t\r\f\v\x01é\u00a0\u2003\u3000漢\u200b',w=20)
    if r.random()<.3: files['f0']=rb(200)
    a=flags('clmwL',.3)
    if r.random()<.2: a+=['--total='+pick(['auto','always','only','never'])]
    a+=r.sample(['f0','f1','f2','-','nofile','.'],r.randint(0,4))
    return a,files,textf(30).encode()
def sortkey():
    o=lambda: ''.join(r.sample('bdfginrhMV',pick([0,0,1,1,2])))
    k='%d'%r.randint(1,3)
    if r.random()<.3: k+='.%d'%r.randint(1,3)
    k+=o()
    if r.random()<.6:
        k+=',%d'%r.randint(1,3)
        if r.random()<.3: k+='.%d'%r.randint(0,3)
        k+=o()
    return ['-k',k]
@gen
def sort():
    alph=pick(['ab \t','aAbB_-. ','0123 -.','01.5KMG -','ab1 2,','é~.a1-0','ab:c'])
    z=r.random()<.05
    kw=dict(alph=alph,w=pick([3,8,12]),lines=20,sep='\0' if z else '\n')
    files=fs(3,**kw)
    if r.random()<.1:
        files['f0']='\n'.join(pick(['jan','FEB',' mar x','Dec','foo','','may 3','MAYBE']) for _ in range(9)).encode()+b'\n'
    if r.random()<.1:
        files['f0']='\n'.join(pick(['1e3','-1E2','nan','inf','-inf','0x10','1e-3','.5','5.','abc','','+7','--1','-nan','1e','0x']) for _ in range(12)).encode()+b'\n'
    if r.random()<.1:
        files['f0']='\n'.join(pick(['a-1.10','a-1.9','a-1.9.tar.gz','a-1.10.tar.gz','.a','.','..','','a1b','a01b','a1~','a1','a','a0','b.txt','b.txt~','b1.2.3','b-1','b_1','B1']) for _ in range(12)).encode()+b'\n'
    a=flags('bdfghinrMV',.08)+flags('usmcC',.08)
    if z: a+=['-z']
    for _ in range(pick([0,0,1,1,2,3])): a+=sortkey()
    if r.random()<.25: a+=['-t',pick([':',' ','a',',','-'])]
    if '-c' in a or '-C' in a: a+=[pick(['f0','f1'])]
    else: a+=r.sample(['f0','f1','f2','-'],r.randint(0,3))
    if r.random()<.05: a+=['-o','f0']
    return a,files,textf(**kw).encode()
if os.path.exists('/tmp/uf/more.py'): exec(open('/tmp/uf/more.py').read())
bad=0
OURS=os.environ.get('OURS','/tmp/ub'); SYS=os.environ.get('SYS','/usr/bin')
def run(binp,a,files,inp):
    d=tempfile.mkdtemp(prefix='uf',dir='/dev/shm'); 
    try:
        for k,v in files.items():
            p=os.path.join(d,k)
            if '/' in k: os.makedirs(os.path.dirname(p),exist_ok=True)
            if v is None: os.makedirs(p,exist_ok=True)
            else: open(p,'wb').write(v)
        try: q=subprocess.run([binp,*a],input=inp,capture_output=True,cwd=d,env=ENV,timeout=1.5 if name=='awk' else 3)
        except subprocess.TimeoutExpired: return ('timeout',),b''
        after={}
        for root,_,ff in os.walk(d):
            for f in ff: after[os.path.relpath(os.path.join(root,f),d)]=open(os.path.join(root,f),'rb').read()
        return (q.returncode,q.stdout,sorted(after.items())),q.stderr
    finally: shutil.rmtree(d,ignore_errors=True)
tool={'awk':'gawk','diffdir':'diff'}.get(name,name); mine={'diffdir':'diff'}.get(name,name)
import collections
stat=collections.Counter()
for i in range(n):
    a,files,inp=gens[name]()
    x,ex=run(os.path.join(SYS,tool),a,files,inp); y,ey=run(os.path.join(OURS,mine),a,files,inp)
    stat[x[0]]+=1
    folded=name=='awk' and (b'division' in ex or b'duplicate case' in ex or any(q in ex for q in (b'uninitialized',b'use scalar',b'not an array',b'internal error',b'in a scalar context')))
    if name=='awk' and len(x)>1: x=(x[0],x[1].replace(b'\0',b''),x[2]); y=(y[0],y[1].replace(b'\0',b''),y[2]) if len(y)>1 else y
    if x!=y and not folded:
        bad+=1
        if bad<=show:
            print('---',i,name,a); print(' files',files); print(' stdin',inp)
            print(' GNU ',x[:2],ex[:300]); print(' ours',y[:2],ey[:300])
            if x[:2]==y[:2]: print(' files differ',x[2],y[2])
print(name,'cases',n,'different',bad,'exit codes',dict(stat))
