"""grow.py SEED SECONDS [JOBS]: real programs, changed a little, as a proc that is called in a `try` again and again,
through C: does what is in use at the end grow with the number of calls?"""
import re,sys,os,subprocess,random,time,types
from concurrent.futures import ThreadPoolExecutor
seed,secs=int(sys.argv[1]),float(sys.argv[2]); jobs=int(sys.argv[3]) if len(sys.argv)>3 else 2
TC=os.environ.get('TC','/tmp/tc6')
src=open('/tmp/w/mut.py').read(); src=src[:src.index("NUMS=re.compile")].replace("sys.argv[1]","'%d'"%(seed+90000)).replace("sys.argv[2]","'0'").replace("sys.argv[3]","'c'")
m=types.ModuleType('m'); exec(compile(src,'mut','exec'),m.__dict__)
D='/tmp/w/lk/grow%d'%seed; os.makedirs(D,exist_ok=True)
def one(n):
    if time.time()-t0>secs: return None
    r=random.Random(seed*1000003+n); f0,s=r.choice(m.srcs); t=m.mutate(s,r) if n%4 else s
    b='%s/p%d'%(D,n); d=os.path.dirname(f0)
    t=re.sub(r'import "(?!std/)([^"]*)"',lambda k:'import "'+os.path.normpath(os.path.join(d,k.group(1)))+'"',t)
    ls=t.split('\n'); im=[l for l in ls if re.match(r'\s*(import\s|;;;omg)',l)]; ot=[l for l in ls if l not in im]
    t='\n'.join(im)+'\nproc zz_all(zz_n) {\n'+'\n'.join(ot)+'\n}\nalloc zz_f := 0\nfor zz in 0..int(args[-1]) { try { zz_all([zz]) } except zz_e { zz_f += 1 } }\npanic("times " + zz_f)\n'
    open(b+'.omg','w',encoding='utf8',errors='surrogateescape').write(t)
    try:
        a=subprocess.run([TC+'/omg','--emit-c',b+'.omg',b+'.c'],capture_output=True,timeout=30)
        if a.returncode: return 0
        a=subprocess.run(['gcc','-O0','-w','-DOMG_SEARCH_EVERY=50','-o',b,b+'.c','-lm','-ldl'],capture_output=True,timeout=100)
        if a.returncode: return 'CC %s %s'%(b,a.stderr[:200])
        g=[]
        for k in ('60','120','240'):
            x=subprocess.run([b,k],stdout=subprocess.DEVNULL,stderr=subprocess.PIPE,stdin=subprocess.DEVNULL,timeout=12,env={**os.environ,'LD_PRELOAD':'/tmp/w/lk/mi2.so'},cwd=D)
            e=x.stderr.decode('utf8','replace'); u=re.search(r'in use (\d+) bytes',e); f=re.search(r'times (\d+)',e)
            if not u or not f: return 'ODD %s %s %s'%(b,x.returncode,e[-200:])
            g.append((int(u.group(1)),int(f.group(1))))
        if g[2][0]-g[1][0]>120*16 and g[1][0]-g[0][0]>60*8: return 'GROWS %s %s %s'%(b,os.path.basename(f0),g)
    except subprocess.TimeoutExpired: return 0
    for e in ('','.c','.omg'): os.remove(b+e)
    return 1 if g[0][1] else 2
t0=time.time(); c={}
with ThreadPoolExecutor(jobs) as ex:
    for x in ex.map(one,range(1,100000) ):
        if isinstance(x,str): print(x,flush=True); x='bad'
        c[x]=c.get(x,0)+1
print({1:'failed each time',2:'went well',0:'no program or too slow',None:'not tried'},c)
