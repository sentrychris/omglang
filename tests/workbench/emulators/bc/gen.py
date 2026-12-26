import random,struct,os
R=random.Random(3); names=[]
def rom(name,swi,r0,r1,r2,r3,data):
    d=bytearray(b'\0'*0x200)
    # ldr r0..r3 from table at 0x100 ; nop ; swi ; b .
    d[0:4]=struct.pack('<I',0xEA00002E); d[0xB2]=0x96
    code=[0xE59F0038,0xE59F1038,0xE59F2038,0xE59F3038,0xE1A00000,0xEF000000|swi<<16,0xEAFFFFFE]
    d[0x20:0x20]=b''
    for i,w in enumerate(code): struct.pack_into('<I',d,0xC0+4*i,w)
    for i,w in enumerate((r0,r1,r2,r3)): struct.pack_into('<I',d,0x100+4*i,w)
    d+=data; d+=b'\0'*(65536-len(d)) if len(d)<65536 else b''
    open(name+'.gba','wb').write(d); names.append(name)
S=0x08000200; W=0x02020000; V=0x06000000; I=0x03000000
def rnd(n,k=256): return bytes(R.randrange(k) for _ in range(n))
def rl(data):
    o=bytearray(struct.pack('<I',0x30|len(data)<<8)); i=0
    while i<len(data):
        j=i
        while j<len(data) and data[j]==data[i] and j-i<130: j+=1
        if j-i>=3: o+=bytes([0x80|(j-i-3),data[i]]); i=j; continue
        s=i
        while i<len(data) and i-s<128 and not(i+2<len(data) and data[i]==data[i+1]==data[i+2]): i+=1
        o+=bytes([i-s-1])+data[s:i]
    while len(o)%4:o.append(0)
    return bytes(o)
def huff(data,bits):
    # fixed tree: complete tree with 2**d leaves
    import math
    syms=sorted(set((x>>s)&((1<<bits)-1) for x in data for s in range(0,8,bits))); 
    while len(syms)&(len(syms)-1) or len(syms)<2: syms.append(syms[0])
    d=int(math.log2(len(syms)))
    # breadth first, nodes at index 1..; children of node pairs
    tree=[0]*512; pos=1; level=[(1)]; nxt=2; tree_len=2*len(syms)
    code={}
    cur=[1]; codes={1:''}
    for dep in range(d):
        new=[]
        for n in cur:
            a=nxt; nxt+=2
            off=((a-(n&~1))//2)-1
            leaf=0xC0 if dep==d-1 else 0
            tree[n]=off&63|leaf
            for b in (0,1): codes[a+b]=codes[n]+str(b); new.append(a+b)
        cur=new
    for n,s in zip(cur,syms): tree[n]=s; code.setdefault(s,codes[n])
    tl=nxt; 
    while tl%4: tl+=1
    tree[0]=tl//2-1
    st=''.join(code[(x>>s)&((1<<bits)-1)] for x in data for s in range(0,8,bits)); st+='0'*(-len(st)%32)
    o=struct.pack('<I',0x20|bits|len(data)<<8)+bytes(tree[:tl])+b''.join(struct.pack('<I',int(st[i:i+32],2)) for i in range(0,len(st),32))
    return o
for n in (64,256,1024):
    for k,nm in ((2,'a'),(16,'b')):
        x=rnd(n,k)
        rom(f'huf4{nm}{n}',0x13,S,W,0,0,huff(x,4)); rom(f'huf4{nm}{n}v',0x13,S,V,0,0,huff(x,4))
    rom(f'huf8{n}',0x13,S,W,0,0,huff(rnd(n,16),8))
    rom(f'rlr{n}',0x14,S,W,0,0,rl(rnd(n))); rom(f'rlz{n}',0x14,S,W,0,0,rl(bytes(n))); rom(f'rlv{n}',0x15,S,V,0,0,rl(bytes(n))); rom(f'rlrv{n}',0x15,S,V,0,0,rl(rnd(n)))
    rom(f'df8{n}',0x16,S,W,0,0,struct.pack('<I',0x81|n<<8)+rnd(n)); rom(f'df8v{n}',0x17,S,V,0,0,struct.pack('<I',0x81|n<<8)+rnd(n)); rom(f'df16{n}',0x18,S,W,0,0,struct.pack('<I',0x82|n<<8)+rnd(n))
    for sb,db in ((1,4),(1,8),(2,4),(4,8),(8,8)):
        rom(f'bup{sb}{db}_{n}',0x10,S+16,W,S,0,struct.pack('<HBBI',n//(db//sb) if db//sb<n else n,sb,db,1).ljust(16,b'\0')+rnd(n))
for n in (1,4,32):
    rom(f'bga{n}',0x0E,S,W,n,0,b''.join(struct.pack('<iihhhhHH',R.randrange(-99999,99999),R.randrange(-99999,99999),120,80,300,200,R.randrange(65536),0) for _ in range(n)))
    rom(f'oba{n}',0x0F,S,W,n,2,b''.join(struct.pack('<hhHH',300,200,R.randrange(65536),0) for _ in range(n)))
    rom(f'obo{n}',0x0F,S,W,n,8,b''.join(struct.pack('<hhHH',300,200,R.randrange(65536),0) for _ in range(n)))
rom('div',6,1000000,7,0,0,b''); rom('atan',9,0x1234,0,0,0,b''); rom('atan2',10,300,400,0,0,b''); rom('sqrt',8,123456,0,0,0,b''); rom('chk',13,0,0,0,0,b''); rom('bias',0x19,1,0,0,0,b''); rom('mid',0x1F,S,60,0,0,struct.pack('<IIII',0,8000<<10,0,0)); rom('getj',0x1A,S,0,0,0,b'')
open('names','w').write(' '.join(x+'.gba' for x in names))
