# cmp.py COUNT NAME: each second on its own: how far the tones are apart that both have in each 1/50 of a second (phases left out), in percent
import sys
import numpy as np
c=int(sys.argv[1]); n=sys.argv[2]; show=int(sys.argv[3]) if len(sys.argv)>3 else 12
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)
a=load(n+'.ref'); b=load(n+'.our'); L=13680*1232/16777216; T=min(len(a)/32768,len(b)/44100); m=24000; res=[]
def rs(x,r,t):
    y=x[int(t*r):int(t*r)+int(L*r)]; k=int(L*m)//2*2; X=np.fft.rfft(y); Z=np.zeros(k//2+1,complex); q=min(len(X),int(6000*L)); Z[:q]=X[:q]/len(y); Z[:int(30*L)]=0; return np.fft.irfft(Z,k)*k
W=np.hanning(960)
def st(y): return np.abs(np.fft.rfft(np.stack([y[i:i+960]*W for i in range(0,len(y)-960,480)]),axis=1))[:,1:240]
for i in range(c):
    t=.012+i*L
    if t+L>T: break
    for ch in (0,1):
        A=st(rs(a[:,ch],32768,t)); B=st(rs(b[:,ch],44100,t+float(sys.argv[4])/1000 if len(sys.argv)>4 else t)); eA=np.sqrt((A**2).sum()); d=np.sqrt(((A-B)**2).sum(1)); e=np.sqrt((d**2).sum())/(eA+1e3); g=np.sqrt((B**2).sum())/(eA+1e-9)
        res.append((e*100,i,ch,g,(np.argsort(-d)[:5]*.02).round(2).tolist(),(d.max()/(np.sqrt((A[d.argmax()]**2).sum())+1e-9)).round(2)))
v=np.array([r[0] for r in res]); print(n,'below 10%%: %d, 20%%: %d, 40%%: %d of %d; middle %.1f%%'%((v<10).sum(),(v<20).sum(),(v<40).sum(),len(v),np.median(v)))
res.sort(key=lambda r:-r[0])
for r in res[:show]: print('   %.0f%% case %d side %d loud x%.2f at %s'%r[:5])
