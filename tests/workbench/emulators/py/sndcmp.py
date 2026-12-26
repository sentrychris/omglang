import sys,os
import numpy as np
out=[]
for l in open(sys.argv[1]):
    n=os.path.basename(l.strip())[:-3]
    try: a=np.fromfile(f'/tmp/w/snd/{n}.ref',dtype='<i2'); b=np.fromfile(f'/tmp/w/snd/{n}.our',dtype='<i2')
    except Exception: continue
    if len(a)<1000 or len(b)<1000: continue
    a=a[:len(a)//2*2].reshape(-1,2).astype(float); b=b[:len(b)//2*2].reshape(-1,2).astype(float)
    a=a[-len(b):] if len(a)>len(b) else a
    r=[]; m=min(len(a),len(b)); a=a[-m:]; b=b[-m:]
    s=int(m*.2)
    for ch in (0,1):
        x=a[s:,ch]-a[s:,ch].mean(); y=b[s:,ch]-b[s:,ch].mean()
        if x.std()<3 and y.std()<3: r.append((1.0,0,1.0)); continue
        k=1
        while k<2*len(x): k*=2
        X=np.fft.rfft(x,k); Y=np.fft.rfft(y,k); c=np.fft.irfft(X*np.conj(Y),k)
        w=np.concatenate((c[:4000],c[-4000:])); i=int(np.argmax(np.abs(w))); lag=i if i<4000 else i-8000
        r.append((w[i]/(np.sqrt((x*x).sum()*(y*y).sum())+1e-9),lag,y.std()/(x.std()+1e-9)))
    out.append((min(r[0][0],r[1][0]),n,r))
out.sort(key=lambda o:abs(o[0]))
print(len(out),'games, correlation above .99:',sum(abs(o[0])>.99 for o in out),' .95:',sum(abs(o[0])>.95 for o in out))
for o in out[:25]: print(o[1],' '.join('%.3f@%d x%.2f'%q for q in o[2]))
print('median gain',np.median([q[2] for o in out for q in o[2] if q[2]!=1.0]), 'median lag',np.median([q[1] for o in out for q in o[2] if q[2]!=1.0]))
