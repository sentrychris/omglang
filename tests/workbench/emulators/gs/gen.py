# gen.py KIND COUNT SEED OUT: a ROM that plays random notes, a second for each case
import sys,random,struct,os
NOCH=os.environ.get("NOCH")
kind,count,seed,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
R=random.Random(seed); T=[]; log=[]
def w(d,o,v): T.append((d,o,v&0xFFFF))
def freq(lo=60,hi=3500): f=lo*(hi/lo)**R.random(); return max(0,min(2047,int(2048-131072/f)))
def env(): 
    v=R.choice([15,15,12,8,R.randrange(16)]); d=R.randrange(2); p=R.choice([0,0,1,2,3,5,7]); return v<<4|d<<3|p
def ctl(f): return f|0x8000|(0x4000 if R.random()<.35 else 0)
def note(d,c):
    if c==0:
        if R.random()<.5: w(d,0x60,R.randrange(8)<<4|R.randrange(2)<<3|R.randrange(1 if not NOCH else 1,8))
        else: w(d,0x60,0)
        w(0,0x62,env()<<8|R.randrange(4)<<6|R.randrange(64)); w(0,0x64,ctl(freq()))
    if c==1: w(d,0x68,env()<<8|R.randrange(4)<<6|R.randrange(64)); w(0,0x6C,ctl(freq()))
    if c==2:
        k=R.random()
        if k<.5:
            bank=R.randrange(2); w(d,0x70,bank<<6)
            for i in range(8): w(0,0x90+2*i,R.randrange(65536))
            d=0
        w(d,0x70,0x80|R.randrange(2)<<6|(R.randrange(2)<<5 if R.random()<.4 else 0)); w(0,0x72,R.choice([0x2000,0x4000,0x6000,0x8000,0x2000,0])|R.randrange(256)); w(0,0x74,ctl(freq(60,1200)))
    if c==3: w(d,0x78,env()<<8|R.randrange(64)); w(0,0x7C,(R.randrange(4,11)<<4|R.randrange(2)<<3|R.randrange(8))|0x8000|(0x4000 if R.random()<.35 else 0))
def change(d):
    k=R.randrange(5)
    if k==0: w(d,0x80,R.randrange(8)|R.randrange(8)<<4|R.randrange(256)<<8)
    elif k==1: w(d,0x82,R.randrange(3))
    elif k==2: w(d,0x64,freq())
    elif k==3: w(d,0x6C,freq())
    else: w(d,0x74,freq(60,1200))
for n in range(count):
    k=R.choice('pqwna') if kind=='x' else kind
    w(2,0x84,0); w(0,0x84,0x80); w(0,0x82,2); w(0,0x80,0xFF77); w(0,0x88,0x200); left=13680-2
    for b in (0x40,0x00):
        w(0,0x70,b)
        for i in range(8): w(0,0x90+2*i,R.randrange(65536))
    while left>0:
        d=min(left,R.choice([300,600,1200,2500,5000,R.randrange(20,2000)])); left-=d
        if left==0: w(d,0x88,0x200); break
        if R.random()<(0 if NOCH else .2): change(d)
        else: note(d,{'p':0,'q':1,'w':2,'n':3}.get(k,R.randrange(4)))
b=bytearray(open('/tmp/w/gs/player.bin','rb').read()); b+=bytes(0x400-len(b))
for t in T: b+=struct.pack('<HHH',*t)
b+=b'\xff\xff'*4; b[0xB2]=0x96; b+=bytes(65536*8-len(b)) if len(b)<524288 else b''
open(out,'wb').write(b)
