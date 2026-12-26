import sys,numpy as np
n=sys.argv[1]; W=int(sys.argv[2]) if len(sys.argv)>2 else 22050
a=np.fromfile(f'/tmp/w/snd/{n}.ref',dtype='<i2').reshape(-1,2)[:,0].astype(float); b=np.fromfile(f'/tmp/w/snd/{n}.our',dtype='<i2').reshape(-1,2)[:,0].astype(float)
print(len(a),len(b)); m=min(len(a),len(b)); a=a[-m:]; b=b[-m:]
for i in range(0,m-W,W):
    x=a[i:i+W]-a[i:i+W].mean(); y=b[i:i+W]-b[i:i+W].mean()
    if x.std()<3 and y.std()<3: print('.',end=' '); continue
    k=65536*2; c=np.fft.irfft(np.fft.rfft(x,k)*np.conj(np.fft.rfft(y,k)),k); w=np.concatenate((c[:4000],c[-4000:])); j=int(np.argmax(np.abs(w)))
    print('%.2f@%d x%.2f'%(w[j]/np.sqrt((x*x).sum()*(y*y).sum()+1e-9),j if j<4000 else j-8000,y.std()/(x.std()+1e-9)),end='  ')
print()
