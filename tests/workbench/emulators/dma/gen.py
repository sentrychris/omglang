# gen.py SEED COUNT gbc|gb : pictures with OAM DMA begun in the middle of them
import sys,random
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
    p=w(p,'F0 44 FE 90 20 FA AF E0 40')            # vblank, LCD off
    def copy(p,src,dst,n): return w(p,f'21{src&255:02X}{src>>8:02X} 11{dst&255:02X}{dst>>8:02X} 01{n&255:02X}{n>>8:02X} 2A 12 13 0B 78 B1 20 F8')
    p=copy(p,0x4000,0x8000,0x2000); p=copy(p,0x6000,0xC000,0x800); p=copy(p,0x6800,0xFE00,0xA0); p=copy(p,0x6900,0xFF80,8)
    if cgb:
        p=copy(p,0x6A00,0xD000,0x100)
        p=w(p,'3E 80 E0 68 E0 6A 21 00 6B 0E 40 2A E0 69 0D 20 FA 0E 40 2A E0 6B 0D 20 FA')
    p=w(p,'3E E4 E0 47 3E 1B E0 48 3E 6C E0 49')
    lcdc=0x83|R.choice([0,4])|R.choice([0,0x10])|R.choice([0,8])
    p=w(p,f'3E{R.randrange(256):02X} E0 42 3E{R.choice([0,0,R.randrange(8)]):02X} E0 43 3E{lcdc:02X} E0 40 11 00 70')
    L=p
    p=w(p,'1A 13 47 F0 44 B8 20 FB 1A 13 6F 26 02 1A 13 E9')
    for i in range(0x200,0x280): d[i]=0
    w(0x280,f'CD 80 FF C3 {L&255:02X} {L>>8:02X}')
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
    for f in range(100):
        for a,b in ((3,70),(75,139)):
            d[q:q+3]=bytes([R.randrange(a,b),R.randrange(0,125),0xC0+R.randrange(8)]); q+=3
    return bytes(d)
for s in range(int(sys.argv[1]),int(sys.argv[1])+int(sys.argv[2])):
    open(f'r/{sys.argv[3]}{s}.gb','wb').write(rom(s,sys.argv[3]=='gbc'))
