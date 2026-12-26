import sys,struct
import numpy as np
nm=sys.argv[1]
d=open(nm+'.gba','rb').read(); o=0x400; n=-1; t=0; b=[bytearray(16),bytearray(16)]; sel=0; fr=0; dim=0; vol=0; ev=[]
L=13680*1232/16777216; S=1232/16777216; why=''
def snap(): return (n,t*S,sel,dim,vol,fr,[[q for y in x for q in (y>>4,y&15)] for x in b],why)
cur=None; seq=[]
while True:
    a,r,v=struct.unpack_from('<HHH',d,o); o+=6
    if a==0xFFFF: break
    if a and cur and a*S>.12: seq.append((cur,a*S))
    if r==0x84 and v==0: n+=1; t=0; sel=0; cur=None; why=''
    t+=a if not(r==0x84 and v==0) else 0
    if r==0x70: sel=v>>6&1; dim=v>>5&1; why+=' %02x'%v
    if r==0x72: vol=v
    if r==0x74: fr=v&0x7FF; why+=' T' if v&0x8000 else ' F'
    if 0x90<=r<0xa0: b[sel^1][r-0x90]=v&255; b[sel^1][r-0x8f]=v>>8; why+=' W%d'%(sel^1) if r==0x90 else ''
    if r==0x74 : cur=snap()
X={e:np.fromfile(nm+'.'+e,dtype='<i2').reshape(-1,2)[:,0].astype(float) for e in ('ref','our')}
for (c,tm,sel,dim,vol,fr,nib,why),dur in seq:
    if vol&0xE000==0: continue
    f=2097152/(2048-fr); out=[]
    for e,r in (('ref',32768),('our',44100)):
        p=(.012+c*L+tm+.05)*r; best=[]
        for frac in (.2,.35,.5,.65,.8):
            y=np.array([X[e][int(p+(k+frac)*r/f)] for k in range(64)])
            if y.std()<20: continue
            for q,w in (('b0',nib[0]*2),('b1',nib[1]*2),('b0b1',nib[0]+nib[1])):
                w=np.array(w,float); c2=[np.corrcoef(y,np.roll(w,-s))[0,1] for s in range(64)]; best.append((round(max(c2),3),q))
        out.append(max(best) if best else '-')
    print(c,round(tm,3),'sel',sel,'dim',dim,'vol %x'%(vol>>13),'f',fr,out,why[-60:])
