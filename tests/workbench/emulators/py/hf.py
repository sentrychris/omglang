# hf.py: which games have more hiss or clicks than in mGBA: the part of the energy from 9 to 15 kHz
import sys,os
import numpy as np
from multiprocessing import Pool
D='/tmp/w/gsnd/'
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64).mean(1)
def en(x,r):
    X=np.abs(np.fft.rfft(x*np.hanning(len(x))))**2; f=np.fft.rfftfreq(len(x),1/r)
    lo=X[(f>40)&(f<15000)].sum(); return [X[(f>a)&(f<b)].sum()/(lo+1e-9) for a,b in ((9000,15000),(4000,9000),(40,300))]+[np.sqrt(lo)/len(x)]
def one(n):
    try: a=load(D+n+'.ref'); b=load(D+n+'.our')
    except Exception: return None
    if len(a)<65536 or a.std()<5 or b.std()<5: return (n,None,a.std() if len(a) else 0,b.std() if len(b) else 0)
    return (n,en(a,32768),en(b,44100))
names=[os.path.basename(l.strip())[:-4] for l in open(D+'list')]
with Pool(4) as p: r=[q for q in p.map(one,names) if q]
print('silent in one:',[(q[0],round(q[2]),round(q[3])) for q in r if q[1] is None and max(q[2],q[3])>5])
s=[(10*np.log10((q[2][0]+1e-7)/(q[1][0]+1e-7)),q) for q in r if q[1]]
s.sort(key=lambda z:-abs(z[0]))
for d,q in s[:int(sys.argv[1])]: print('%-42s hf %+5.1f dB  ref %.4f our %.4f | mid %.3f %.3f | low %.2f %.2f'%(q[0][:42],d,q[1][0],q[2][0],q[1][1],q[2][1],q[1][2],q[2][2]))
