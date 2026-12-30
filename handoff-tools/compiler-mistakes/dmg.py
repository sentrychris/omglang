# damage .omgb files: omg must say it is damaged, or run it without a crash of itself
import random,subprocess,sys,os,concurrent.futures as cf
seed=int(sys.argv[1]); N=int(sys.argv[2]); random.seed(seed)
T='/tmp/tc0/omg'
srcs=['/tmp/w/s1.omg','/tmp/w/adv/a1.omg','/tmp/w/adv/a2.omg','/tmp/w/adv/a3.omg']
os.makedirs('/tmp/w/dmg',exist_ok=True)
base=[]
for i,s in enumerate(srcs):
    o=f'/tmp/w/dmg/b{i}.omgb'; subprocess.run([T,'--compile',s,o],check=True,capture_output=True); base.append(open(o,'rb').read())
def one(k):
    r=random.Random(seed*100000+k); b=bytearray(r.choice(base))
    m=r.randrange(4)
    if m==0: b=b[:r.randrange(len(b))]
    else:
        for _ in range(r.choice([1,1,2,5])):
            p=r.randrange(8 if r.random()<.1 else len(b)); 
            if m==1: b[p]=r.randrange(256)
            elif m==2: b[p]^=1<<r.randrange(8)
            else: del b[p:p+r.randrange(1,9)]
    f=f'/tmp/w/dmg/d{k}.omgb'; open(f,'wb').write(b); res=[]
    for way in (['--vm',f],[f],['--build',f,f+'.x'],['--emit-c',f,f+'.c'],['--emit-js',f,f+'.js'],['--disasm',f]):
        try:
            p=subprocess.run([T]+way,capture_output=True,timeout=20,stdin=subprocess.DEVNULL)
            e=p.stderr.decode('utf8','replace')+p.stdout.decode('utf8','replace')[-300:]
            if p.returncode<0 or ('src/' in e) : res.append((k,way[0],p.returncode,e.strip()[-200:]))
        except subprocess.TimeoutExpired: res.append((k,way[0],'timeout',''))
    for x in ('.x','.c','.js',''):
        if not res and os.path.exists(f+x): os.remove(f+x)
    return res or [(k,"ok",p.returncode,e.strip()[-70:])]
with cf.ThreadPoolExecutor(4) as ex:
    for r in ex.map(one,range(N)):
        for x in r: print(x)
