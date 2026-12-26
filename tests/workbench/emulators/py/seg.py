# where in time two recordings differ: correlation of each half second, with one lag
import sys
import numpy as np
D='/tmp/w/gsnd/'; n=sys.argv[1]
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
a=load(D+n+'.ref'); b=load(D+(sys.argv[2] if len(sys.argv)>2 else n)+'.our')
T=min(len(a)/32768,len(b)/44100); t=np.arange(int(T*24000))/24000
def rs(x,r):
    N=int(T*r); X=np.fft.rfft(x[:N]); X[int(5000*T):]=0; X[:int(20*T)]=0; m=int(T*24000); return np.fft.irfft(X[:m//2+1],m)*m/N if m<=N else None
A=rs(a,32768); B=rs(b,44100); k=12000
for i in range(0,len(A)-k,k):
    x=A[i:i+k]; y=B[i:i+k]; 
    if x.std()<2 and y.std()<2: print('%.1fs quiet'%(i/24000)); continue
    c=np.fft.irfft(np.fft.rfft(x,2*k)*np.conj(np.fft.rfft(y,2*k)),2*k)/k/(x.std()*y.std()+1e-9); w=2400; z=np.concatenate((c[:w],c[-w:])); j=int(np.argmax(np.abs(z))); print('%.1fs %.3f@%.1fms x%.2f'%(i/24000,z[j],(j if j<w else j-2*w)/24,y.std()/(x.std()+1e-9)),end=';  ')
print()
