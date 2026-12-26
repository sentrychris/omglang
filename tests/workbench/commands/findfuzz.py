import random,subprocess,sys,os,tempfile,shutil,collections
seed=int(sys.argv[1]);N=int(sys.argv[2]);show=int(sys.argv[3])
r=random.Random(seed); pick=r.choice
ENV={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8','TZ':'Europe/Berlin','HOME':'/tmp'}
import time
NOW=int(time.time())
NAMES=['a','b','c.c','x.o','A','a b','é','.h','ab','lib','B.c']
def tree(d,depth,rel,allp):
    for n in r.sample(NAMES,r.randint(0,6 if depth else 7)):
        p=d+'/'+n; k=r.random(); rp=rel+'/'+n; allp.append(rp)
        if k<.35 and depth<3:
            os.mkdir(p); tree(p,depth+1,rp,allp)
            if r.random()<.2: os.chmod(p,pick([0o700,0o755,0o1777,0o2755]))
        elif k<.5: os.symlink(pick(['a','../a','nope','.','..','../b/c.c','b','x.o','self',n]),p)
        elif k<.54: os.mkfifo(p)
        elif k<.6 and allp:
            t=os.path.join(ROOT,pick(allp)[2:]) if False else None
            open(p,'w').write('')
        else:
            open(p,'wb').write(b'x'*pick([0,0,1,3,511,512,513,1024,5000,20000]))
            os.chmod(p,pick([0o644,0o755,0o600,0o4755,0o400,0o664,0o777,0o1644,0o000]))
        if not os.path.islink(p):
            t=NOW-pick([0,30,59,61,3600,86399,86401,86400*2+5,86400*3-5,86400*30,40])
            LATER.append((p,t))
def num(m): return pick(['','+','-'])+str(r.randint(0,m))
def glob(): return pick(['*','a*','*.c','?','[ab]*','*b','.*','[!a]*','a?b','A','*.[co]','\\*','é','[[:upper:]]*','x.o'])
def prim(depth=0):
    m=r.random()
    if m<.2: x=glob(); return [pick(['-name','-iname']) if 'upper' not in x else '-name',x]
    if m<.26: return [pick(['-path','-wholename','-ipath']),pick(['*/a/*','./a*','*b','*/[ab]*','*.c','t/*'])]
    if m<.36: return ['-type',pick(['f','d','l','p','f,d','l,f','d','f'])]
    if m<.39: return ['-xtype',pick(['f','d','l','p'])]
    if m<.45: return ['-size',num(5)+pick(['','c','k','w','b'])]
    if m<.48: return ['-empty']
    if m<.54: return ['-perm',pick(['644','-644','/222','u+x','-u+x','/u+s','-g+w,o+r','a=r','/a+x','0','-0','/0','u=rwx,go=rx','1777','-2000'])]
    if m<.6: return [pick(['-mtime','-mmin']),pick(['','+','-'])+str(pick([0,1,2,3,29,60,1440,30]))]
    if m<.63: return ['-newer','t/ref']
    if m<.66: return ['-links',num(3)]
    if m<.7: return [pick(['-regex','-iregex']),pick(['.*a','.*/[ab]','.*\\(a\\|b\\)','.*/a+','.*/.','.*\\.c','.*/a?b.*','.*(a).*','t/.*b'])]
    if m<.73: return ['-lname',glob()]
    if m<.75: return ['-samefile','t/ref']
    if m<.78: return ['-prune']
    if m<.8: return [pick(['-true','-false'])]
    if m<.82: return ['-uid',num(1)]
    if m<.84: return [pick(['-readable','-writable','-executable'])]
    if m<.85: return ['-user',pick(['root','0','daemon'])]
    if m<.9: return ['!']+prim(depth+1)
    if depth<2: return ['(']+expr(depth+1)+[')']
    return ['-true']
def action():
    m=r.random()
    if m<.3: return ['-print']
    if m<.35: return ['-print0']
    if m<.5: return ['-printf',pick(['%p %s\n','%f|%h|%P|%H\n','%d %y %Y %l\n','%m %M %n\n','%Tc %TH:%TM %T@\n','%-10f|%10s|%k %b\n','%#m %u %g %U %G\n','%i %D %F\n','%T+ %Tx\n'])]
    if m<.62: return ['-exec','echo','X','{}','y{}z',';']
    if m<.7: return ['-exec','printf','%s\\n','{}','+']
    if m<.74: return ['-execdir','echo','{}',';']
    if m<.77: return ['-execdir','printf','%s\\n','{}','+']
    if m<.8: return ['-exec','false','{}',pick([';','+'])]
    if m<.84: return ['-fprint','out']
    if m<.87: return ['-ls']
    if m<.93: return ['-delete']
    return ['-exec','test','-f','{}',';','-print']
def expr(depth=0):
    e=[]
    for i in range(r.randint(1,3)):
        if i: e+=pick([[],[],['-a'],['-o'],['-o'],['-or']])
        e+=prim(depth)
    if r.random()<.35 and not depth: e+=pick([[],[],['-o']])+action()
    return e
def call():
    a=pick([[],[],[],['-L'],['-H'],['-P']])
    a+=pick([['t']]*6+[['t/'],['./t'],['t/a','t/b'],['t','nofile'],['t/a','t']])
    if r.random()<.2: a+=['-maxdepth',str(r.randint(0,3))]
    if r.random()<.2: a+=['-mindepth',str(r.randint(0,3))]
    if r.random()<.1: a+=[pick(['-depth','-xdev','-daystart'])]
    if r.random()<.9: a+=expr()
    return a
def snap(d):
    o=[]
    for root,dd,ff in os.walk(d):
        for x in dd+ff: o.append(os.path.relpath(root+'/'+x,d))
    return sorted(o)
def build(d,st):
    global LATER
    r.setstate(st); LATER=[]
    os.mkdir(d+'/t'); tree(d+'/t',0,'t',[])
    open(d+'/t/ref','w').write('r'); os.link(d+'/t/ref',d+'/t/ref2')
    LATER.append((d+'/t/ref',NOW-86400))
    for p,t in LATER: os.utime(p,(t,t))
    for root,dd,ff in os.walk(d):
        os.utime(root,(NOW-7000,NOW-7000))
        for x in ff+dd:
            if os.path.islink(root+'/'+x): os.utime(root+'/'+x,(NOW-7000,NOW-7000),follow_symlinks=False)
def go(b,a,st):
    d=tempfile.mkdtemp(dir='/dev/shm',prefix='ff'); 
    try:
        build(d,st)
        try: q=subprocess.run([b,*a],capture_output=True,cwd=d,env=ENV,timeout=5,stdin=subprocess.DEVNULL)
        except subprocess.TimeoutExpired: return ('timeout',),b''
        o=q.stdout
        o=sorted(o.split(b'\0' if '-print0' in a else b'\n'))
        out=sorted(open(d+'/out','rb').read().split(b'\n')) if os.path.exists(d+'/out') else None
        return (q.returncode,o,out,snap(d)),q.stderr
    finally: shutil.rmtree(d,ignore_errors=True)
import re
def norm(x):
    if x[0]=='timeout': return x
    f=lambda l: re.sub(rb'^ *\d+ ','I '.encode(),l)
    return (x[0],[re.sub(rb'^( *\d+)(?= )',b'I',l) for l in x[1]])+x[2:]
bad=0; cnt=collections.Counter()
for i in range(N):
    st=r.getstate(); d=tempfile.mkdtemp(dir='/dev/shm'); build(d,st); shutil.rmtree(d,ignore_errors=True)
    a=call(); st2=r.getstate()
    x,ex=go('/usr/bin/find',a,st); y,ey=go('/tmp/ub/find',a,st); r.setstate(st2)
    cnt[x[0]]+=1
    if norm(x)!=norm(y) and not (x[1:]==y[1:] and x[0]+y[0]==1 and (b'Too many' in ex+ey or b'Not a dir' in ex)):
        bad+=1
        if bad<=show:
            print('---',i,a); print(' codes',x[0],y[0]); 
            for k in range(1,min(len(x),len(y))):
                if x[k]!=y[k]: print('  only GNU',[z for z in (x[k] or []) if z not in (y[k] or [])][:6],' only ours',[z for z in (y[k] or []) if z not in (x[k] or [])][:6], len(x[k] or []),len(y[k] or []))
            print(' ',ex[:200],ey[:200])
print('find cases',N,'different',bad,dict(cnt))
