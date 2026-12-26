import random,sys,os
LOGO=bytes.fromhex('CEED6666CC0D000B03730083000C000D0008111F8889000EDCCC6EE6DDDDD999BBBB67636E0EECCCDDDC999FBBB9333E')
def rom(name,typ,ramc,banks,menu=None,logos=()):
    d=bytearray(b'\xff'*(banks*16384))
    for b in range(banks):
        o=b*16384
        for i in range(0,16384,16): d[o+i]=b&255; d[o+i+1]=b>>8; d[o+i+2]=(i>>4)&255
        d[o+0x100:o+0x102]=b'\x18\xfe'
        if b==0 or b in logos:
            d[o+0x104:o+0x134]=LOGO; d[o+0x143]=0; d[o+0x147]=typ; d[o+0x149]=ramc
            d[o+0x134:o+0x143]=bytes(15)
            c=0
            for i in range(0x134,0x14d): c=(c-d[o+i]-1)&255
            d[o+0x14d]=c
    if menu: d[0x147]=1
    open(name+'.gb','wb').write(d)
R=random.Random(7)
def ops(name,gen,n):
    with open(name+'.ops','w') as f:
        for _ in range(n):
            for o in gen(): f.write(' '.join(map(str,o))+'\n')
rda=lambda: [('r',R.choice((0,1,2)) + 16*R.randrange(0x400)) , ('r',0x4000+R.choice((0,1))+16*R.randrange(0x400)),('r',0xA000+R.choice((0,1,2,0x1fff,0x800,0x1ff,0x200,0x10,R.randrange(0x2000))))]
def basic(vals):
    def g():
        o=[]
        k=R.random()
        if k<.55: o.append(('w',R.choice((0,0x100,0x1fff,0x2000,0x2100,0x2fff,0x3000,0x3fff,0x4000,0x5fff,0x6000,0x7fff)),R.choice(vals)))
        elif k<.8: o.append(('w',0xA000+R.choice((0,1,2,0x1fff,0x800,0x1ff,0x200,R.randrange(0x2000))),R.randrange(256)))
        return o+rda()
    return g
V=[0,1,2,3,0xA,0x0A,0x0A,0x1A,0x1F,0x20,0x21,0x3F,0x40,0x41,0x60,0x7F,0x80,0xFF,0xE,4,5,8,9,0x10,0x12,0xE0]
rom('mbc1',3,3,128); ops('mbc1',basic(V),4000)
rom('mbc1s',3,2,4); ops('mbc1s',basic(V),2000)
rom('mbc1m',3,3,64,logos=(16,32,48)); ops('mbc1m',basic(V),4000)
rom('mbc2',6,0,16); ops('mbc2',basic(V),4000)
rom('mbc3',0x13,3,128); ops('mbc3',basic(V),4000)
rom('mbc30',0x13,5,256); ops('mbc30',basic(V),4000)
rom('mbc5',0x1b,4,512); ops('mbc5',basic(V),4000)
rom('mbc5r',0x1e,3,64); ops('mbc5r',basic(V),4000)
rom('huc1',0xff,3,64); ops('huc1',basic(V),4000)
rom('mmm01a',0x0d,4,512,logos=()); ops('mmm01a',basic(V),6000)
rom('mmm01b',0x0d,3,64,menu=True,logos=(62,)); ops('mmm01b',basic(V),6000)
rom('mbc1k',2,1,8); ops('mbc1k',basic(V),2000)
def rtc():
    k=R.random(); o=[]
    if k<.3: o.append(('w',R.choice((0,0x2000,0x4000,0x6000)),R.choice(V+[0xA]*9+[8,9,10,11,12]*4)))
    elif k<.6:
        o+= [('w',0,0xA),('w',0x4000,R.randrange(8,13)),('w',0xA000,R.choice((0,1,59,58,23,22,255,254,0x40,1,0,0,30,99)))]
    elif k<.9: o+=[('w',0x6000,0),('w',0x6000,1),('w',0,0xA)]+[x for s in range(8,13) for x in (('w',0x4000,s),('r',0xA000))]
    elif k<.93: o.append(('t',R.choice((1000,4194304,4194300,2000000))))
    return o+rda()
rom('rtc',0x10,3,128); ops('rtc',rtc,1200)
def huc3():
    k=R.random(); o=[]
    if k<.2: o.append(('w',R.choice((0,0x2000,0x4000,0x6000)),R.choice(V+[0xB,0xC,0xD,0xE]*3)))
    elif k<.6:
        i=R.choice((0,0,0,1,3,0x58,0x5b,0x5f)); o+=[('w',0,0xB),('w',0xA000,0x40|(i&15)),('w',0xA000,0x50|(i>>4))]
        for _ in range(R.randrange(1,8)): o.append(('w',0xA000,R.choice((0x30,0x10,0x10,0x20))|R.randrange(16)))
        o+=[('w',0,0xC),('r',0xA000)]
    elif k<.9:
        o+=[('w',0,0xB),('w',0xA000,0x40),('w',0xA000,0x50)]
        for _ in range(7): o+=[('w',0,0xB),('w',0xA000,0x10),('w',0,0xC),('r',0xA000)]
    elif k<.95: o+=[('w',0,0xB),('w',0xA000,0x60|R.choice((0,1,2))),('w',0,0xC),('r',0xA000),('w',0,0xD),('r',0xA000)]
    return o+rda()
rom('huc3',0xfe,3,64); ops('huc3',huc3,2500)
def mbc7():
    k=R.random(); o=[]
    if k<.1: o.append(('w',R.choice((0,0x2000,0x4000)),R.choice(V+[0xA,0x40]*8)))
    elif k<.25: o+=[('w',0xA000,0x55),('w',0xA010,0xAA)]+[('r',0xA000+16*i) for i in range(16)]
    else:
        o+=[('w',0,0xA),('w',0x4000,0x40)]
        def bits(v,n):
            for i in range(n-1,-1,-1):
                b=(v>>i)&1; o.extend([('w',0xA080,0x80|b<<1),('w',0xA080,0xC0|b<<1),('r',0xA080)])
        a=R.randrange(8)
        c=R.choice(('ewen','ewen','read','read','read','write','write','write','erase','ewds','eral','wral') if R.random()<.3 else ('ewen','read','read','write','write','erase'))
        o.append(('w',0xA080,0)); 
        if c=='ewen': bits(0b10011000000|0,11) if False else bits(0b1<<10|0b0011<<6,11)
        if c=='ewds': bits(1<<10,11)
        if c=='read': bits(1<<10|0b1000<<6|a,11); bits(0,16)
        if c=='write': bits(1<<10|0b0100<<6|a,11); bits(R.randrange(65536),16); bits(0,3)
        if c=='erase': bits(1<<10|0b1100<<6|a,11); bits(0,3)
        if c=='eral': bits(1<<10|0b0010<<6,11); bits(0,8)
        if c=='wral': bits(1<<10|0b0001<<6,11); bits(R.randrange(65536),16); bits(0,3)
    return o+rda()
rom('mbc7',0x22,0,64); ops('mbc7',mbc7,2500)
def cam():
    k=R.random(); o=[]
    if k<.4: o.append(('w',R.choice((0,0x2000,0x4000)),R.choice(V+[0xA,0x10]*6)))
    elif k<.6: o.append(('w',0xA000+R.choice((1,2,3,4,0x35,0x36,0x7f,0x80,0x1000)),R.randrange(256)))
    x=rda()[:2]; return o+x+[('r',0xA000+R.choice((0,1,0x80,0x7f,0x1000,0x1fff)))]
rom('cam',0xfc,4,64); ops('cam',cam,3000)
