import sys,os,glob
import numpy as np
from PIL import Image
a,b=sys.argv[1],sys.argv[2]; shots=sys.argv[3].split(',')
def load(p):
    try: return np.asarray(Image.open(p).convert("RGB")).astype(np.int16)
    except Exception: return None
rows=[]
for f in sorted(glob.glob(b+"/*."+shots[0]+".ppm")):
    n=os.path.basename(f)[:-len("."+shots[0]+".ppm")]
    r=[]
    for s in shots:
        x,y=load(f"{a}/{n}.{s}.ppm"),load(f"{b}/{n}.{s}.ppm")
        if x is None or y is None or x.shape!=y.shape: r.append(-1); continue
        r.append(round(100*float((np.abs(x-y).max(axis=2)<=int(sys.argv[5]) if len(sys.argv)>5 else np.abs(x-y).max(axis=2)<=18).mean()),1))
    rows.append((min(r),n,r))
rows.sort()
good=sum(1 for r in rows if r[0]>=99)
print("of",len(rows),"with every shot >=99%:",good, " shots>=99%:",sum(sum(1 for q in r[2] if q>=99) for r in rows))
for r in rows[:int(sys.argv[4]) if len(sys.argv)>4 else 60]: print(r[1],r[2])
