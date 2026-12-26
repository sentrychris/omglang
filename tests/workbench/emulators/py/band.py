import sys
import numpy as np
D='/tmp/w/gsnd/'; n=sys.argv[1]; t0=float(sys.argv[2]); d=1.0
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)[:,0]
a=load(D+n+'.ref'); b=load(D+n+'.our'); m=48000
def rs(x,r): X=np.fft.rfft(x[int(t0*r):int((t0+d)*r)]); Z=np.zeros(m//2+1,complex); k=min(len(X),len(Z)); Z[:k]=X[:k]/len(x[int(t0*r):int((t0+d)*r)]); return Z
A=rs(a,32768); B=rs(b,44100)
for lo,hi in ((30,100),(100,200),(200,400),(400,800),(800,1600),(1600,3200),(3200,6400),(6400,12000)):
    X=np.zeros_like(A); Y=X.copy(); X[lo:hi]=A[lo:hi]; Y[lo:hi]=B[lo:hi]; c=np.fft.irfft(X*np.conj(Y),m)*m/2; e=np.sqrt((abs(X)**2).sum()*(abs(Y)**2).sum()); w=2400; z=np.concatenate((c[:w],c[-w:])); j=int(np.argmax(z)); print('%d-%d %.3f@%.2f'%(lo,hi,z[j]/e,(j if j<w else j-2*w)/48),end='; ')
print()
