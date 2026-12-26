import glob,os
import numpy as np
def ppm(p): d=open(p,'rb').read(); return np.frombuffer(d[-69120:],np.uint8).reshape(144,160,3).astype(int)
for f in sorted(glob.glob('/tmp/w/sg/o/*.300.ppm')):
    n=os.path.basename(f)[:-8]; r=[]; col=[]
    for s in (300,600,900):
        try: a,b=ppm(f'/tmp/w/sg/o/{n}.{s}.ppm'),ppm(f'/tmp/w/sg/r/{n}.{s}.ppm')
        except Exception as e: r.append(-1); continue
        r.append(round(100*float((abs(a-b).max(2)<=8).mean()),1)); col.append(int((np.ptp(b,axis=2)>8).sum()))
    print(n[:40],r,'coloured dots',col)
print('--- games without colours of their own: same shades?')
for f in sorted(glob.glob('/tmp/w/sg/o/*.900.ppm')):
    n=os.path.basename(f)
    a,b=ppm(f),ppm('/tmp/w/sg/r/'+n)
    if (abs(a-b).max(2)<=8).mean()>0.5: continue
    k=a[:,:,0]*65536+a[:,:,1]*256+a[:,:,2]; j=b[:,:,0]*65536+b[:,:,1]*256+b[:,:,2]
    pairs={}; 
    for x,y in zip(k.ravel(),j.ravel()): pairs[(x,y)]=pairs.get((x,y),0)+1
    best={}
    for (x,y),c in pairs.items(): best[x]=max(best.get(x,0),c)
    print(n,round(100*sum(best.values())/23040,2),len(pairs))
