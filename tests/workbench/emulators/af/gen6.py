import struct,random,sys
exec(open('/tmp/w/af/gen.py').read().split("for n in range(seed")[0])
import re
def arm_ok(R,top):
    while True:
        w=arm(R); 
        if top==10: return w
        cls=(w>>25)&7
        if (w&0x0FBF0000)==0x010F0000 or (w&0x0C000000)==0 or cls==2:
            rd=(w>>12)&15; hi=(w>>16)&15
            mul=(w&0x0F0000F0)==0x90; lng=(w&0x0F0000F0) in (0x00800090&0x0F0000F0,) or (w&0x0F8000F0)==0x00800090
            if mul and hi>=top: continue
            if lng and (hi>=top or rd>=top): continue
            if not mul and not lng and rd>=top: continue
        if cls==4 and (w>>20)&1 and w&0x300: continue
        return w
def thumb_ok(R,top):
    while True:
        w=thumb(R)
        if (w>>12)==0xD: continue
        if top==6: return w
        if w<0x2000 or 0x4000<=w<0x4800 or 0x5000<=w<0x9000: rd=w&7
        elif w<0x5000 or 0xA000<=w<0xB000: rd=(w>>8)&7
        else: rd=0
        if rd==5: continue
        return w
AL=14<<28
def group(R,T,inloop):
    # loads and stores that move their base, blocks, stacks
    top=(5 if inloop else 6) if T else (8 if inloop else 10); r=lambda:R.randrange(top); c=R.choice([14]*5+list(range(14)))<<28
    if T:
        k=R.randrange(6); b=R.choice([6,7])
        if k==0:
            l=R.randrange(1,1<<top); n=bin(l).count('1'); return [0xB400|l|R.randrange(2)<<8]+[thumb_ok(R,5) for _ in range(R.randrange(3))]+[0xBC00|R.choice([l])] if False else [0xB400|l]+[thumb_ok2(R) for _ in range(R.randrange(3))]+[0xBC00|sum(1<<x for x in R.sample(range(top),n))]
        if k==1: l=R.randrange(1,1<<top); n=bin(l).count('1'); return [R.choice([0xC000,0xC800])|b<<8|l, 0x3800|b<<8|4*n]
        if k==2: i=r(); return [0x2000|i<<8|R.randrange(256), 0x5000|R.randrange(8)<<9|i<<6|b<<3|r()]
        if k==3: return [R.choice([0x9000,0x9800])|r()<<8|R.randrange(64)]
        if k==4: l=1<<b; n=bin(l).count('1'); return [0xC000|b<<8|l, 0x3800|b<<8|4*n]
        return [0x4800|r()<<8|R.randrange(20)]
    b=R.choice([10,11]); k=R.randrange(7); base=AL|0x0280C000|b<<16|R.randrange(256); off=R.randrange(0x100); u=R.randrange(2)<<23
    if k==0:  # post-index and writeback, word and byte
        return [base, c|0x04000000|R.choice([0,1<<24|1<<21])|u|R.randrange(2)<<22|R.randrange(2)<<20|12<<16|r()<<12|off]
    if k==1:  # register offset
        i=r(); sh=R.randrange(3)<<7 if R.random()<.7 else (R.randrange(24,32)<<7|R.choice([1,2])<<5)
        return [AL|0x02000000|i<<16|i<<12|R.randrange(256), base, c|0x06000000|R.choice([0,1<<24,1<<24|1<<21])|u|R.randrange(2)<<22|R.randrange(2)<<20|12<<16|r()<<12|sh|i]
    if k==2:  # halfwords
        l=R.randrange(2); sh=R.choice([1,2,3]) if l else 1; h=R.randrange(256)
        return [base, c|R.choice([0,1<<24|1<<21])|u|1<<22|l<<20|12<<16|r()<<12|(h>>4)<<8|0x90|sh<<5|(h&15)]
    if k==3:  # halfwords by register
        i=r(); l=R.randrange(2); sh=R.choice([1,2,3]) if l else 1
        return [AL|0x02000000|i<<16|i<<12|R.randrange(256), base, c|R.choice([0,1<<24,1<<24|1<<21])|u|l<<20|12<<16|r()<<12|0x90|sh<<5|i]
    if k==4:  # blocks with writeback
        return [base, c|0x08000000|R.randrange(4)<<23|1<<21|R.randrange(2)<<20|12<<16|R.randrange(1,1<<top)]
    if k==5:  # base in the list
        l=R.randrange(2); w=R.randrange(2); return [base, c|0x08000000|R.randrange(4)<<23|w<<21|l<<20|12<<16|(R.randrange(0,1<<top) if l or not w else 0)|1<<12]
    return [AL|0x051F0000|R.randrange(2)<<22|r()<<12|R.randrange(64)*4]   # ldr rd,[pc,#-n]
def thumb_ok2(R):
    while True:
        w=thumb_ok(R,5)
        if (w&0xFF00)!=0xB000: return w
def body(R,T,n):
    out=[]
    while len(out)<n:
        k=R.random()
        if .16<=k<.36: out+=group(R,T,False); continue
        if k<.10:           # skip a few
            m=R.randrange(1,6)
            if T: out.append(0xD000|R.randrange(14)<<8|(m-1)); out+=[thumb_ok(R,6) for _ in range(m)]
            else: out.append(R.randrange(14)<<28|0x0A000000|(m-1)); out+=[arm_ok(R,10) for _ in range(m)]
        elif k<.16:         # a loop
            m=R.randrange(1,9); c=R.randrange(1,40)
            if T:
                out.append(0x2500|c); b=sum([group(R,1,True) if R.random()<.2 else [thumb_ok(R,5)] for _ in range(m)],[]); m=len(b); out+=b; out.append(0x3D01); out.append(0xD100|((-(m+1)-2)&255))
            else:
                out.append(0xE3A08000|c); b=sum([group(R,0,True) if R.random()<.2 else [arm_ok(R,8)] for _ in range(m)],[]); m=len(b); out+=b; out.append(0xE2588001); out.append(0x1A000000|((-(m+1)-2)&0xFFFFFF))
        else: out.append(thumb_ok(R,6) if T else arm_ok(R,10))
    return out
class A:
    def __init__(s,base): s.b=base; s.w=[]; s.lit=[]
    def e(s,w): s.w.append(w)
    def ldr(s,r,v): s.lit.append((len(s.w),r,v)); s.w.append(0)
    def done(s,nxt):
        s.ldr(12,nxt); s.e(0xE12FFF1C)
        for i,r,v in s.lit:
            s.w[i]=0xE59F0000|r<<12|(4*(len(s.w)-i)-8); s.w.append(v&0xFFFFFFFF)
        return b''.join(struct.pack('<I',x) for x in s.w)
PH=24
DUMP=int(sys.argv[3]) if len(sys.argv)>3 else None
def dump(s,T,b):
    open('blk.bin','wb').write(b''.join(struct.pack('<H' if T else '<I',w) for w in b)); open('blk.t','w').write('%d %x'%(T,s))
for n in range(seed,seed+cnt):
    R=random.Random(n); d=bytearray(0x60000); d[0xB2]=0x96; struct.pack_into('<I',d,0,0xEA00002E)
    a=A(0xC0); a.ldr(0,0x08000400); a.ldr(1,0x03007FFC); a.e(0xE5810000)
    a.ldr(0,0x04000000); a.ldr(1,0x00C00000|(0x10000-R.choice([310,401,523,700,1000,3001]))); a.e(0xE5801100); a.ldr(1,0x8 if (tm:=1) else 0); a.e(0xE5801200); a.e(0xE3A01001); a.e(0xE5801208)
    z=a.done(0x08001000); d[0xC0:0xC0+len(z)]=z
    # the handler: tells the timer and the BIOS that it was here, counts, and spoils what it may spoil
    h=[0xE3A03301,0xE2833C02,0xE1D300B2,0xE1C300B2,0xE2433C02,0xE5131008,0xE1811000,0xE5031008,0xE59F2018,0xE5921000,0xE2811001,0xE5821000,0xE3A0C000,0xE1B00000,0xE3E01000,0xE12FFF1E,0x02009000]
    struct.pack_into('<%dI'%len(h),d,0x400,*h)
    slots=[0x03002000,0x03002600,0x03004000+4*R.randrange(64),0x02002000,0x02002600+4*R.randrange(32)]; live={}
    for i in range(0x8000,0x10000): d[i]=R.randrange(256)
    for p in range(PH):
        a=A(0); base=0x1000+p*0x200; src=0x20000+p*0x800; s=R.choice(slots); k=R.random()
        if s not in live or k<.35:
            T=R.randrange(2); b=body(R,T,R.randrange(8,120)); 
            for i,w in enumerate(b): 
                if T: struct.pack_into('<H',d,src+2*i,w)
                else: struct.pack_into('<I',d,src+4*i,w)
            ln=len(b)*(2 if T else 4)
            struct.pack_into('<I' if not T else '<H',d,src+ln,0xE12FFF1E if not T else 0x4770); ln+=4
            m=R.randrange(5); a.ldr(13,0x03007E00); a.ldr(0,0x08000000+src); a.ldr(1,s); wd=(ln+31)//32*8
            if m==0: a.ldr(2,wd); a.e(0xE4903004); a.e(0xE4813004); a.e(0xE2522001); a.e(0x1AFFFFFB)
            elif m==1: a.ldr(2,wd//8); a.e(0xE8B00FF8&~0x800|0x800); a.w[-1]=0xE8B007F8; a.e(0xE8A107F8); a.e(0xE2522001); a.e(0x1AFFFFFB)
            elif m==2: a.ldr(2,0x84000000|wd); a.ldr(3,0x040000D4); a.e(0xE8830007)
            elif m==3: a.ldr(2,0x80000000|wd*2); a.ldr(3,0x040000D4); a.e(0xE8830007)
            else: a.ldr(2,wd|(0x04000000 if (f:=R.randrange(2)) else 0)); a.e(0xEF0B0000 if f else 0xEF0C0000)
            live[s]=(T,b)
        elif k<.85:
            T,b=live[s]; mir=R.choice([0,0,0,0x40000 if s<0x03000000 else 0xFF0000])
            for _ in range(R.randrange(1,6)):
                # only plain instructions are replaced, so that loops still end
                i=R.randrange(len(b)); w=b[i]
                if T and ((w>>12) in (0xB,0xC,0x3,0x5) or (w>>12)==2 or (w>>12)==0xD or w==0x3D01 or (w&0xFF00)==0x2500 or (i+1<len(b))and False): continue
                if not T and ((w>>25)&7==5 or (w>>16)&15==12 or (w>>12)&15==12 or (w&0x0FE00000)==0x02000000 or w==0xE2588001 or (w&0xFFFFF000)==0xE3A08000): continue
                nw=thumb_ok(R,5) if T else arm_ok(R,8); b[i]=nw
                ad=s+mir+i*(2 if T else 4); a.ldr(0,nw); a.ldr(1,ad)
                if T: a.e(0xE1C100B0)
                elif R.random()<.7: a.e(0xE5810000)
                else: a.e(0xE1C100B0); a.e(0xE1A00820); a.e(0xE1C100B2)
        T,b=live[s]
        if DUMP is not None and p==DUMP: dump(s,T,b)
        regs=[val(R) for _ in range(12)]; regs[10]=0x02001000+R.choice([0,0,1,2,3]); regs[11]=0x03001000+R.choice([0,0,1,2,3])
        if T: regs[6]=0x02001000+R.choice([0,0,1,2]); regs[7]=0x03001000+R.choice([0,0,1,2])
        tab=0x800+p*0x30; struct.pack_into('<12I',d,tab,*regs)
        a.ldr(12,0x08000000+tab); a.e(0xE89C0FFF); a.e(0xE328F000|R.randrange(16)|2<<8); a.ldr(13,0x03006800)
        a.ldr(12,s|T); a.e(0xE1A0E00F); a.e(0xE12FFF1C)
        a.e(0xE10FC000); a.ldr(14,0x02008000+64*p); a.e(0xE88E3FFF)
        z=a.done(0x08001000+(p+1)*0x200); assert len(z)<=0x200; d[base:base+len(z)]=z
    struct.pack_into('<I',d,0x1000+PH*0x200,0xEAFFFFFE)
    open(f'r/{n}.gba','wb').write(d)
