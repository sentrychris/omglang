# fr.py NAME CASE: loudest tone in each 1/40 s of both
import sys
import numpy as np
n,i=sys.argv[1],int(sys.argv[2]); L=13680*1232/16777216
for e,r in (('ref',32768),('our',44100)):
    x=np.fromfile(n+'.'+e,dtype='<i2').reshape(-1,2)[:,0].astype(float); o=[]
    for j in range(40):
        p=int((.012+i*L+j*.025)*r); y=x[p:p+int(.025*r)]; Y=np.abs(np.fft.rfft(y*np.hanning(len(y)),r)); o.append('%d'%Y[:6000].argmax() if y.std()>30 else '-')
    print(e,' '.join(o))
