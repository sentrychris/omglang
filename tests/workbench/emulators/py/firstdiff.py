# first picture at which ours and mGBA differ, and the shift there
import subprocess,sys,os
import numpy as np
def ppm(p):
    d=open(p,'rb').read(); return np.frombuffer(d[-240*160*3:],np.uint8).reshape(160,240,3).astype(np.int16)
for n in sys.argv[1:]:
    F=range(2,420); os.makedirs('ph',exist_ok=True); a=[];b=[]
    for f in F: a+=['--shot',str(f),f'ph/a.{f}.ppm']; b+=['--shot',str(f),f'ph/b.{f}.ppm']
    r=f'/tmp/roms/hbgba/{n}.gba'
    p=[subprocess.Popen(['./a11',r,'421','--play','--raw']+a,stdout=subprocess.DEVNULL),subprocess.Popen(['./ref',r,'421','--play']+b,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)]
    [x.wait() for x in p]
    A={f:ppm(f'ph/a.{f}.ppm') for f in F}; B={f:ppm(f'ph/b.{f}.ppm') for f in F}
    out=[];last=None
    for f in F:
        c=[(-(np.abs(A[f]-B[f+d]).max(2)<=18).mean(),abs(d),d) for d in range(-5,41) if f+d in B]
        m=min(c); d=m[2] if -m[0]>.995 else None
        if d!=last: out.append(f'{f}:{d}'); last=d
    print(n,' '.join(out)[:300])
