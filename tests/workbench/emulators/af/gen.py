import struct,random,sys
# gen.py SEED COUNT : random ARM and THUMB programs as ROMs
seed,cnt=int(sys.argv[1]),int(sys.argv[2])
S=0x08000200
SPECIAL=[0xffffffff,0xfffffffe,0x80000000,0xc0000000,0xffff8000,0xffffff80,0,1,2,0x7fffffff,0x80000000,0xffffffff,0xffff,0x8000,0xff,31,32,33,0x100,0x80000001]
def val(R): return R.choice(SPECIAL) if R.random()<.6 else R.getrandbits(32)
B1,B2=10,11      # base registers: r10 EWRAM, r11 IWRAM
def arm(R):
    c=R.choice([14]*6+list(range(14)))<<28
    k=R.random(); rd=R.randrange(10); rn=R.choice(list(range(10))+[R.randrange(13),15]); rm=R.choice(list(range(13))+[15]); rs=R.randrange(10)
    if k<.55:
        op=R.randrange(16); s=1 if 8<=op<12 else R.randrange(2)
        if R.random()<.35: o=0x02000000|R.randrange(4096)
        elif R.random()<.6: o=(R.choice([0,1,30,31]) if R.random()<.4 else R.randrange(32))<<7|R.randrange(4)<<5|rm
        else: o=rs<<8|R.randrange(4)<<5|16|rm
        return c|o|op<<21|s<<20|rn<<16|(rd<<12 if not 8<=op<12 else 0)
    if k<.62: 
        rm=R.randrange(10); a=R.randrange(2); return c|a<<21|rd<<16|(R.randrange(10)<<12 if a else 0)|rs<<8|0x90|rm
    if k<.68:
        lo,hi=R.sample(range(10),2); return c|0x00800000|R.randrange(4)<<21|hi<<16|lo<<12|rs<<8|0x90|R.randrange(10)
    b=R.choice([B1,B2])
    if k<.80:   # ldr/str imm
        off=R.randrange(0x200); return c|0x04000000|1<<24|R.randrange(2)<<23|R.randrange(2)<<22|R.randrange(2)<<20|b<<16|rd<<12|off
    if k<.90:   # halfwords
        l=R.randrange(2); sh=R.choice([1,2,3]) if l else 1; off=R.randrange(256)
        return c|1<<24|R.randrange(2)<<23|1<<22|l<<20|b<<16|rd<<12|(off>>4)<<8|0x90|sh<<5|(off&15)
    if k<.95:   # ldm/stm without writeback
        return c|0x08000000|R.randrange(4)<<23|R.randrange(2)<<20|b<<16|(R.randrange(1,1024))
    if k<.97: return c|0x01000090|R.randrange(2)<<22|b<<16|rd<<12|R.randrange(10)   # swp
    if k<.985: return c|0x010F0000|rd<<12  # mrs
    return c|0x0328F000|R.randrange(16)<<0|(2<<8)   # msr flags, #imm
def thumb(R):
    k=R.random(); r=lambda:R.randrange(8); lo=lambda:R.randrange(6)
    if k<.14: return R.randrange(3)<<11|(R.choice([0,1,30,31]) if R.random()<.4 else R.randrange(32))<<6|r()<<3|lo()
    if k<.26: return 0x1800|R.randrange(4)<<9|r()<<6|r()<<3|lo()
    if k<.40: return 0x2000|R.randrange(4)<<11|lo()<<8|R.randrange(256)
    if k<.62: return 0x4000|R.randrange(16)<<6|r()<<3|lo()
    if k<.68:
        op=R.randrange(3); h2=R.randrange(2); return 0x4400|op<<8|h2<<6|r()<<3|lo()
    if k<.70: return 0x4800|lo()<<8|R.randrange(64)
    if k<.90:   # memory by r6/r7 as base
        b=R.choice([6,7]); f=R.choice([0x6000,0x6800,0x7000,0x7800,0x8000,0x8800]); return f|R.randrange(32)<<6|b<<3|lo()
    if k<.94: return 0xA000|R.randrange(2)<<11|lo()<<8|R.randrange(256)
    if k<.97: return 0xB000|R.randrange(2)<<7|R.randrange(4)
    b=lo(); return R.choice([0xD000|R.randrange(14)<<8|0,0xD000|R.randrange(14)<<8|1])
for n in range(seed,seed+cnt):
    R=random.Random(n); T=n%2; d=bytearray(0x4000); d[0xB2]=0x96
    struct.pack_into('<I',d,0,0xEA00002E)
    code=[]
    # r12 -> table; ldmia r12,{r0-r11}; msr flags
    code+=[0xE28FC000|(0x100-0xC8),0xE89C0FFF]
    code+=[0xE328F000|R.randrange(16)|2<<8, 0xE3A0C000|R.randrange(256)]
    regs=[val(R) for _ in range(12)]; regs[10]=0x02001000+R.choice([0,0,1,2,3]); regs[11]=0x03001000+R.choice([0,0,1,2,3])
    if T: regs[6]=0x02001000+R.choice([0,0,1,2]); regs[7]=0x03001000+R.choice([0,0,1,2]); code+=[0xE28FE001|((0x200-0xD8)>>2)|0xF00] ; code[-1]=0xE28FEF00|((0x200-0xD8)>>2); code+=[0xE38EE001,0xE12FFF1E]
    else: code+=[0xEA000000|((0x200-0xD8)>>2)]
    for i,w in enumerate(code): struct.pack_into('<I',d,0xC0+4*i,w)
    for i,w in enumerate(regs): struct.pack_into('<I',d,0x100+4*i,w)
    for i in range(0x1000,0x4000): d[i]=R.randrange(256)
    N=300
    if T:
        for i in range(N): struct.pack_into('<H',d,0x200+2*i,thumb(R))
        struct.pack_into('<H',d,0x200+2*N,0xE7FE)
        struct.pack_into('<H',d,0x200+2*N+2,0xE7FE)
    else:
        for i in range(N): struct.pack_into('<I',d,0x200+4*i,arm(R))
        struct.pack_into('<I',d,0x200+4*N,0xEAFFFFFE)
    open(f'r/{n}.gba','wb').write(d+bytes(0x44000))
