# for each game: the middle of the correlations of all half seconds, each with its own lag, and how loud ours is
import sys,os
import numpy as np
from multiprocessing import Pool
D='/tmp/w/gsnd/'
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
def one(n):
    try: a=load(D+n+'.ref'); b=load(D+n+'.our')
    except Exception: return None
    T=min(len(a)/32768,len(b)/44100); T=int(T*2)/2
    if T<2: return None
    def rs(x,r):
        N=int(T*r); X=np.fft.rfft(x[:N]); X[int(5000*T):]=0; X[:int(20*T)]=0; m=int(T*24000); return np.fft.irfft(X[:m//2+1],m)*m/N
    A=rs(a,32768); B=rs(b,44100); k=12000; w=2400; out=[]; g=[]
    for i in range(0,len(A)-k+1,k):
        x=A[i:i+k]; y=B[i:i+k]
        if x.std()<5 and y.std()<5: continue
        c=np.fft.irfft(np.fft.rfft(x,2*k)*np.conj(np.fft.rfft(y,2*k)),2*k)/k/(x.std()*y.std()+1e-9); z=np.concatenate((c[:w],c[-w:])); j=int(np.argmax(np.abs(z))); out.append(z[j]); g.append(y.std()/(x.std()+1e-9))
    if len(out)<2: return (n,None)
    return (n,float(np.median(np.abs(out))),float(np.median(g)),sum(o<0 for o in out),len(out))
if __name__=='__main__':
    names=[os.path.basename(l.strip())[:-4] for l in open(D+'list')]
    with Pool(4) as p: r=[q for q in p.map(one,names) if q]
    s=[q for q in r if q[1] is not None]; s.sort(key=lambda q:q[1])
    print(len(s),'with sound,',len(r)-len(s),'without; >.98',sum(q[1]>.98 for q in s),' >.95',sum(q[1]>.95 for q in s),' >.9',sum(q[1]>.9 for q in s),' loudness off by >10%',sum(abs(q[2]-1)>.1 for q in s))
    for q in s[:int(sys.argv[1]) if len(sys.argv)>1 else 30]: print('%-40s %.3f x%.2f turned %d/%d'%(q[0][:40],q[1],q[2],q[3],q[4]))
