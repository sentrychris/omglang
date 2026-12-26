import subprocess,sys,os,glob
from concurrent.futures import ThreadPoolExecutor
import numpy as np
def ppm(p):
    d=open(p,'rb').read(); return np.frombuffer(d[-240*160*3:],np.uint8).reshape(160,240,3)
T=[60,200,400,600]; W=40
names=sorted({os.path.basename(p).rsplit('.',2)[0] for p in glob.glob('outr/*.60.ppm')})
def same(a,b): return (np.abs(a.astype(np.int16)-b).max(2)<=18).mean()*100
def one(n):
    f0=[t for t in T if same(ppm(f'outr/{n}.{t}.ppm'),ppm(f'refout/{n}.{t}.ppm'))<99]
    if not f0: return None
    r=[]
    fr=sorted({f for t in f0 for f in range(max(2,t-W),t+W+1)})
    a=[]
    for f in fr: a+=['--shot',str(f),f'ph/{n}.{f}.ppm']
    subprocess.run(['./ref',f'/tmp/roms/hbgba/{n}.gba',str(fr[-1]+1),'--play']+a,capture_output=True,timeout=100)
    for t in f0:
        o=ppm(f'outr/{n}.{t}.ppm'); best=max(((same(o,ppm(f'ph/{n}.{f}.ppm')),-abs(f-t),f-t) for f in range(max(2,t-W),t+W+1) if os.path.exists(f'ph/{n}.{f}.ppm')))
        r.append((t,round(best[0],1),best[2]))
    for f in fr:
        try: os.remove(f'ph/{n}.{f}.ppm')
        except OSError: pass
    return n,r
with ThreadPoolExecutor(4) as ex: res=[x for x in ex.map(one,names) if x]
ok=[x for x in res if all(b>=99 for _,b,_ in x[1])]
print(len(res),'games differ,',len(ok),'found again elsewhere in time')
for n,r in sorted(res,key=lambda x:min(b for _,b,_ in x[1])): print(n,' '.join(f'{t}:{b}%@{d:+d}' for t,b,d in r))
