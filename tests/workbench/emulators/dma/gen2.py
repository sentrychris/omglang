# gen.py SEED COUNT gbc|gb : pictures with OAM DMA begun in the middle of them
import sys,random,os
ONLY=[int(x,16) for x in os.environ.get('ONLY','').split()]
def rom(seed,cgb):
    R=random.Random(seed); d=bytearray(0x8000)
    d[0x100:0x104]=bytes([0,0xC3,0x50,0x01])
    logo=bytes.fromhex('CEED6666CC0D000B03730083000C000D0008111F8889000EDCCC6EE6DDDDD999BBBB67636E0EECCCDDDC999FBBB9333E'); d[0x104:0x134]=logo
    d[0x143]=0x80 if cgb else 0
    c=0; 
    for i in range(0x134,0x14D): c=(c-d[i]-1)&255
    d[0x14D]=c
    def w(at,h):
        b=bytes.fromhex(h.replace(' ','')); d[at:at+len(b)]=b; return at+len(b)
    p=0x150
    p=w(p,'F3 31 FF DF')
    if cgb and os.environ.get('DS'): p=w(p,'3E 30 E0 00 3E 01 E0 4D 10 00')
    p=w(p,'F0 44 FE 90 20 FA AF E0 40')            # vblank, LCD off
    def copy(p,src,dst,n): return w(p,f'21{src&255:02X}{src>>8:02X} 11{dst&255:02X}{dst>>8:02X} 01{n&255:02X}{n>>8:02X} 2A 12 13 0B 78 B1 20 F8')
    p=copy(p,0x4000,0x8000,0x2000); p=copy(p,0x6000,0xC000,0x800); p=copy(p,0x6800,0xFE00,0xA0); p=copy(p,0x6900,0xFF80,8)
    if cgb:
        p=copy(p,0x6A00,0xD000,0x100)
        p=w(p,'3E 80 E0 68 E0 6A 21 00 6B 0E 40 2A E0 69 0D 20 FA 0E 40 2A E0 6B 0D 20 FA')
    p=w(p,'3E E4 E0 47 3E 1B E0 48 3E 6C E0 49')
    if 'WX' in os.environ: p=w(p,f'3E{int(os.environ["WX"]):02X} E0 4B 3E{R.randrange(100):02X} E0 4A')
    lcdc=(0x20 if 'WX' in os.environ else 0)|0x83|R.choice([0,4])|R.choice([0,0x10])|R.choice([0,8])
    p=w(p,f'3E{R.randrange(256):02X} E0 42 3E{R.choice([0,0,R.randrange(8)]):02X} E0 43 3E{lcdc:02X} E0 40 11 00 70')
    L=p
    p=w(p,'1A 13 47 F0 44 B8 20 FB 1A 13 6F 26 03 1A 13 4F 1A 13 E9')
    for i in range(0x300,0x380): d[i]=0
    w(0x380,f'E2 C3 {L&255:02X} {L>>8:02X}')
    for i in range(0x4000,0x5800): d[i]=R.randrange(256)&R.randrange(256)
    for i in range(0x5800,0x6000): d[i]=R.randrange(256)
    def oam(q):
        near=R.randrange(16,150)
        for i in range(40):
            y=R.randrange(0,168) if R.random()<.4 else near+R.randrange(-6,7)
            d[q+i*4:q+i*4+4]=bytes([y&255,R.randrange(0,172),R.randrange(256),R.randrange(256)&(0xB7 if cgb else 0xF0)|(R.randrange(8) if cgb else 0)])
    for k in range(9): oam(0x6000+k*0x100)
    w(0x6900,'E0 46 3E 28 3D 20 FD C9')
    for i in range(0x6B00,0x6B80): d[i]=R.randrange(256)
    q=0x7000
    regs=ONLY or [0x42,0x43,0x47,0x48,0x49,0x4A,0x4B,0x40]
    if cgb: regs=[r for r in regs if r not in(0x47,0x48,0x49)]
    k=[lcdc]
    for f in range(100):
        for a in range(4,140,17):
            r=R.choice(regs); v=R.randrange(256)
            if r==0x40: v=0x81|R.randrange(128)
            if r==0x4B: v=R.choice([v,R.randrange(0,20),R.randrange(150,170)])
            if r==0x4A: v=R.randrange(0,144)
            d[q:q+4]=bytes([a+R.randrange(0,14),R.randrange(20,126),r,v]); q+=4
    return bytes(d)
for s in range(int(sys.argv[1]),int(sys.argv[1])+int(sys.argv[2])):
    open(f'r/{sys.argv[3]}{s}.gb','wb').write(rom(s,sys.argv[3]=='gbc'))
