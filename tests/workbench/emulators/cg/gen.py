import random
R=random.Random(5)
def rom(name,code,strings=(),size=65536):
    d=bytearray(R.randbytes(size)); d[0:4]=bytes.fromhex('feffffea'); d[0xa0:0xac]=b'TESTCART    '; d[0xac:0xb0]=code; d[0xb0:0xb2]=b'01'; d[0xb2]=0x96; d[0xb3:0xbd]=bytes(10); d[0xc4:0xca]=bytes(6)
    c=0
    for i in range(0xa0,0xbd): c=(c-d[i])&255
    d[0xbd]=(c-0x19)&255; p=0x1000
    for s in strings: d[p:p+len(s)]=s; p+=64
    open(name+'.gba','wb').write(d)
def put(name,ops):
    with open(name+'.ops','w') as f:
        for o in ops: f.write(o[0]+' '+' '.join('%x'%(x&0xffffffff) for x in o[1:])+'\n')
G=0x080000C4
def rtc(n,ctrl=True,wr=True):
    o=[('h',G+4,1)]
    for _ in range(n):
        k=R.random()
        if k<.12:
            o+=[(R.choice('hh'),G+R.choice((0,0,2,4)),R.randrange(16)),('H',G)]; o.append(('h',G+4,1)); continue
        cmd=R.choice((0x60,0x62,0x63,0x63,0x64,0x65,0x65,0x65,0x66,0x67,0x67,0x68,0x6A,0x6C,0x61,0x6E,0x6F))
        if R.random()<.1: cmd=R.randrange(256)
        o+=[('h',G,1),('h',G+2,7),('h',G,5)]
        for i in range(7,-1,-1):
            b=(cmd>>i)&1; o+=[('h',G,4|b<<1),('h',G,4|b<<1),('h',G,5|b<<1)]
        n8=R.choice((1,3,7,8))
        if cmd&1:
            o.append(('h',G+2,5))
            for i in range(n8*8): o+=[('h',G,4),('h',G,5),('S',G)]
        else:
            for i in range(n8*8):
                b=R.randrange(2); o+=[('h',G,4|b<<1),('h',G,5|b<<1)]
        o+=[('h',G,1),('h',G+2,7)]
        if R.random()<.3: o+=[('H',G),('H',G+2),('H',G+4)]
    return o
rom('rtc',b'BPEE',(b'FLASH1M_V103',b'SIIRTC_V001')); put('rtc',rtc(900))
D=0x040000B0
def dma3(src,dst,n): return [('w',0x040000D4,src),('w',0x040000D8,dst),('w',0x040000DC,0x80000000|n),('t',3000)]
def ee(n,bits):
    o=[]
    E=0x0D000000; B=0x02000000; C=0x02001000
    def bitsw(l): return [('h',B+2*i,x) for i,x in enumerate(l)]
    def ad(a): return [(a>>i)&1 for i in range(bits-1,-1,-1)]
    for _ in range(n):
        a=R.choice((0,1,2,3,(1<<min(bits,10))-1)) 
        if R.random()<.5:
            l=[1,0]+ad(a)+[R.randrange(2) for _ in range(64)]+[0]
            o+=bitsw(l)+dma3(B,E,len(l))+[('t',150000),('H',E)]
        else:
            l=[1,1]+ad(a)+[0]
            o+=bitsw(l)+dma3(B,E,len(l))+dma3(E,C,68)+[('H',C+2*i) for i in range(68)]
    return o
rom('ee6',b'AXXE',(b'EEPROM_V122',)); put('ee6',ee(160,6))
rom('ee14',b'AXYE',(b'EEPROM_V122',)); put('ee14',ee(160,14))
def fl(n,big):
    S=0x0E000000; o=[]
    cmd=lambda c:[('b',S+0x5555,0xAA),('b',S+0x2AAA,0x55),('b',S+0x5555,c)]
    o+=cmd(0x90)+cmd(0xF0)
    ads=[0,1,2,0xFFFF,0x1000,0x5555,0x2AAA,0x1FFF,0x8000,0xF000]
    for _ in range(n):
        k=R.random(); a=S+R.choice(ads)
        if k<.4: o+=cmd(0xA0)+[('b',a,R.randrange(256)),('t',2000)]
        elif k<.5: o+=cmd(0x90)+[('B',S),('B',S+1)]+cmd(0xF0)
        elif k<.62: o+=cmd(0x80)+[('b',S+0x5555,0xAA),('b',S+0x2AAA,0x55),('b',S+(a&0xF000),0x30),('t',300000)]
        elif k<.64: o+=cmd(0x80)+cmd(0x10)+[('t',300000)]
        elif k<.75 and big: o+=cmd(0xB0)+[('b',S,R.randrange(2))]
        elif k<.8: o.append(('b',a,R.randrange(256)))
        o+=[('B',S+R.choice(ads)) for _ in range(4)]
    return o
rom('fl64',b'AXZE',(b'FLASH512_V131',)); put('fl64',fl(1500,0))
rom('fl128',b'AXVE',(b'FLASH1M_V103',)); put('fl128',fl(1500,1))
rom('sram',b'AXWE',(b'SRAM_V113',)); put('sram',[x for _ in range(2000) for x in (('b',0x0E000000+R.choice((0,1,2,3,4,0x7ffc,0x8000,0xfffc,0x1234)),R.getrandbits(8)),(R.choice('BHW'),0x0E000000+R.choice((0,4,0x7ffc,0x8000,0xfffc,0x1234))))])

def light(n):
    o=[('h',G+4,1),('h',G+2,7)]
    for _ in range(n):
        if R.random()<.7: o.append(('l',R.randrange(101)))
        o+=[('h',G,2),('h',G,2),('h',G,0)]
        for i in range(R.choice((20,120,240,255))): o+=[('h',G,1),('L',G),('h',G,0)]
        o.append(('L',G))
        if R.random()<.3: o+=rtc(1)+[('h',G+2,7),('h',G,0)]
    return o
rom('light',b'U3IE',(b'EEPROM_V124',b'SIIRTC_V001')); put('light',light(120))
def gyro(n):
    o=[('h',G+4,1),('h',G+2,0xB)]
    for _ in range(n):
        if R.random()<.7: o.append(('z',R.randrange(-100,101)))
        m=8*R.randrange(2)
        o+=[('h',G,3|m),('h',G,2|m)]
        for i in range(16): o+=[('h',G,0|m),('h',G,2|m),('G',G)]
        o.append(('R',0))
    return o
rom('gyro',b'RZWE',(b'SRAM_V113',)); put('gyro',gyro(400))
def rumb(n):
    o=[('h',G+4,1),('h',G+2,8)]
    for _ in range(n): o+=[('h',G,8*R.randrange(2)),('R',0)]
    return o
rom('rumb',b'V49E',(b'SRAM_V113',)); put('rumb',rumb(300))
def tilt(n):
    S=0x0E000000; o=[]
    for _ in range(n):
        o.append(('x',R.randrange(-100,101),R.randrange(-100,101)))
        if R.random()<.9: o.append(('b',S+0x8000,0x55))
        if R.random()<.9: o.append(('b',S+0x8100,0xAA))
        o+=[('B',S+0x8200+0x100*i) for i in range(4)]+[('B',S+R.choice((0,0x8000,0x8100,0x8600)))]
    return o
rom('tilt',b'KYGE',(b'EEPROM_V122',)); put('tilt',tilt(500))
