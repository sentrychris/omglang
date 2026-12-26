import sys, numpy as np
D='/tmp/w/gsnd/'
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
def rs(x,r,T,lo,hi):
    N=int(T*r); X=np.fft.rfft(x[:N]); X[int(hi*T):]=0; X[:int(lo*T)]=0; m=int(T*24000); return np.fft.irfft(X[:m//2+1],m)*m/N
n=sys.argv[1]; k=int(float(sys.argv[2])*24000); lo,hi=int(sys.argv[3]),int(sys.argv[4])
a=load(D+n+'.ref'); b=load(D+n+'.our'); T=int(min(len(a)/32768,len(b)/44100)*2)/2
A=rs(a,32768,T,lo,hi);B=rs(b,44100,T,lo,hi);w=3600;o=[]
for i in range(w,len(A)-k-w,k):
    y=B[i:i+k]
    if y.std()<5: o.append('-'); continue
    x=A[i-w:i+k+w]
    c=np.correlate(x,y,'valid'); e=np.sqrt(np.convolve(x*x,np.ones(k),'valid')*(y@y))+1e-9; z=c/e; j=int(np.argmax(z)); o.append('%.2f@%.1f'%(z[j],(j-w)/24))
print(' '.join(o[int(sys.argv[5]):int(sys.argv[6])]))
