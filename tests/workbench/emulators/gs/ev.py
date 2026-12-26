# ev.py ROM CASE [NAME]: the writes of a case and how loud both are in each 1/20 s
import sys,struct
import numpy as np
d=open(sys.argv[1],'rb').read(); o=0x400; n=-1; t=0; out=[]
while True:
    a,r,v=struct.unpack_from('<HHH',d,o); o+=6
    if a==0xFFFF: break
    if r==0x84 and v==0: n+=1; t=0
    t+=a
    if n==int(sys.argv[2]) and not 0x90<=r<0xA0: out.append('%.3f %02x=%04x'%(t*1232/16777216,r,v))
print('; '.join(out[2:]))
nm=sys.argv[1][:-4]; L=13680*1232/16777216; i=int(sys.argv[2])
for e,r,s in (('ref',32768,.012),('our',44100,.012)):
    x=np.fromfile(nm+'.'+e,dtype='<i2').reshape(-1,2).astype(float); k=int(r*.05); p=int((s+i*L)*r); print(e,' '.join('%d/%d'%(x[p+j*k:p+j*k+k,0].std(),x[p+j*k:p+j*k+k,1].std()) for j in range(20)))
