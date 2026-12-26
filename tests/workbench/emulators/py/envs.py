import sys, numpy as np
D='/tmp/w/gsnd/'
def load(p): a=np.fromfile(p,dtype='<i2'); return a[:len(a)//2*2].reshape(-1,2).astype(np.float64)
for n in sys.argv[1:]:
    a=load(D+n+'.ref'); b=load(D+n+'.our')
    print(n,len(a)/32768,len(b)/44100)
    print(' ref',[int(a[int(i*16384):int((i+1)*16384)].std()) for i in range(int(len(a)/16384))]); print(' our',[int(b[int(i*22050):int((i+1)*22050)].std()) for i in range(int(len(b)/22050))])
