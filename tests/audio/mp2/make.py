"""Writes MP2 and MP1 files at random: python3 make.py OUT SEED FRAMES. A row of frames of layer II or I with
anything that a frame can say, and random numbers in it. README.md in the folder above says how to compare."""
import random,sys
def bands(p): return [l for n,l in p for _ in range(n)]
A=[0,3,7,15,31,63,127,255,511,1023,2047,4095,8191,16383,32767,65535]
B=[0,3,5,7,9,15,31,63,127,255,511,1023,2047,4095,8191,65535]
C=[0,3,5,7,9,15,31,65535]; D=[0,3,5,65535]
E=[0,3,5,9,15,31,63,127,255,511,1023,2047,4095,8191,16383,32767]; F=E[:8]
G=[0,3,5,7,9,15,31,63,127,255,511,1023,2047,4095,8191,16383]; H=[0,3,5,9]
T=[bands([(3,A),(8,B),(12,C),(4,D)]),bands([(3,A),(8,B),(12,C),(7,D)]),bands([(2,E),(6,F)]),bands([(2,E),(10,F)]),bands([(4,G),(7,F),(19,H)])]
S2=[0,32,48,56,64,80,96,112,128,160,192,224,256,320,384]; S1=[0,32,64,96,128,160,192,224,256,288,320,352,384,416,448]
L2=[0,8,16,24,32,40,48,56,64,80,96,112,128,144,160]; L1=[0,32,48,56,64,80,96,112,128,144,160,176,192,224,256]
def make(seed,frames):
    r=random.Random(seed); layer=r.choice([1,2,2,2]); first=r.random()<0.65; rate=r.randrange(3); mode=r.randrange(4)
    ch=1 if mode==3 else 2; hz=[44100,48000,32000][rate]>>(0 if first else 1); out=bytearray(); soft=r.choice([0,6,12,20])
    while True:
        speeds=(S1 if layer==1 else S2) if first else (L1 if layer==1 else L2)
        si=r.randrange(1,15); k=speeds[si]
        # what the standard rules out for layer II
        if layer==2 and first and (ch==1 and k>192 or ch==2 and k in(32,48,56,80)): continue
        break
    for f in range(frames):
        pad=r.randrange(2); crc=r.randrange(2); ext=r.randrange(4)
        size=((12000*k//hz+pad)*4) if layer==1 else 144000*k//hz+pad
        bits=[]
        def put(v,n):
            for i in range(n-1,-1,-1): bits.append(v>>i&1)
        put(0x7ff,11); put(3 if first else 2,2); put(4-layer,2); put(1-crc,1); put(si,4); put(rate,2); put(pad,1); put(0,1); put(mode,2); put(ext,2); put(0,4)
        if crc: put(0,16)     # filled in later
        room=size*8-len(bits); bound=0 if ch==1 else (ext+1)*4 if mode==1 else 32
        if layer==1:
            al=[[0]*32,[0]*32]; room-=4*32*ch if bound>=32 or ch==1 else 4*(bound*2+32-bound)
            for b in r.sample(range(32),32):
                for c in range(ch if b<bound else 1):
                    v=r.randrange(15)
                    n=0 if v==0 else v+1
                    cost=12*n+6*(ch if b>=bound else 1)
                    if n and cost<=room: al[c][b]=v; room-=cost
                if b>=bound and ch==2: al[1][b]=al[0][b]
            for b in range(32):
                for c in range(ch if b<bound else 1): put(al[c][b],4)
            for b in range(32):
                for c in range(ch):
                    if al[c][b]: put(r.randrange(soft,63),6)
            for s in range(12):
                for b in range(32):
                    for c in range(ch if b<bound else 1):
                        if al[c][b]: n=al[c][b]+1; put(r.randrange((1<<n)-1),n)
        else:
            each=k//ch; t=T[4 if not first else (3 if rate==2 else 2) if each<56 else 1 if each>80 and rate!=1 else 0]
            N=len(t); nb=lambda l:{16:4,8:3,4:2}[len(l)]; al=[[0]*32,[0]*32]
            for b in range(N): room-=nb(t[b])*(ch if b<bound else 1)
            for b in r.sample(range(N),N):
                for c in range(ch if b<bound else 1):
                    v=r.randrange(len(t[b])); n=t[b][v]
                    if not n: continue
                    per={3:5,5:7,9:10}.get(n,3*n.bit_length())
                    cost=12*per+(2+18)*(ch if b>=bound else 1)
                    if cost<=room: al[c][b]=v; room-=cost
                if b>=bound and ch==2: al[1][b]=al[0][b]
            for b in range(N):
                for c in range(ch if b<bound else 1): put(al[c][b],nb(t[b]))
            way=[[r.randrange(4) for _ in range(32)] for _ in range(2)]
            for b in range(N):
                for c in range(ch):
                    if al[c][b]: put(way[c][b],2)
            for b in range(N):
                for c in range(ch):
                    if al[c][b]:
                        for _ in range({0:3,1:2,2:1,3:2}[way[c][b]]): put(r.randrange(soft,63),6)
            for s in range(12):
                for b in range(N):
                    for c in range(ch if b<bound else 1):
                        n=t[b][al[c][b]]
                        if not n: continue
                        if n in(3,5,9): put(r.randrange(n**3),{3:5,5:7,9:10}[n])
                        else:
                            for _ in range(3): put(r.randrange(n),n.bit_length())
        assert len(bits)<=size*8,(len(bits),size*8)
        while len(bits)<size*8: bits.append(0)
        fr=bytearray(int(''.join(map(str,bits[i:i+8])),2) for i in range(0,len(bits),8)); out+=fr
    return bytes(out),(layer,first,hz,k,mode)
if __name__=='__main__':
    b,what=make(int(sys.argv[2]),int(sys.argv[3])); open(sys.argv[1],'wb').write(b); print(*what)
