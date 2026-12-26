import struct,random
exec(open('gen.py').read().split("for n in (64,256,1024):")[0]); names.clear()
def lit(n):
    x=rnd(n); o=bytearray(struct.pack('<I',0x10|n<<8))
    for i in range(0,n,8): o+=b'\0'+x[i:i+8]
    while len(o)%4:o.append(0)
    return bytes(o),(n+7)//8,n,0
def cp(n,l,disp=1):
    # 8 literals, then copies of length l
    o=bytearray(struct.pack('<I',0x10|n<<8)); o+=b'\0'+rnd(8); p=8; c=0; fl=1
    while p<n:
        o.append(0xFF); fl+=1
        for _ in range(8):
            if p>=n: break
            o+=bytes([(l-3)<<4|(disp-1)>>8,(disp-1)&255]); p+=l; c+=1
    while len(o)%4:o.append(0)
    return bytes(o),fl,8,c
L=[]
def add(nm,swi,dst,d):
    rom(nm,swi,S,dst,0,0,d[0]); L.append((nm,)+d[1:])
for n in (8,64,512,2048): add(f'lit{n}',0x11,W,lit(n)); add(f'litv{n}',0x12,V,lit(n)); add(f'liti{n}',0x11,0x03000000,lit(n))
for n,l in ((32,3),(2048,3),(2048,10),(2048,18),(512,18)): add(f'cp{n}_{l}',0x11,W,cp(n,l,2)); add(f'cpv{n}_{l}',0x12,V,cp(n,l,2)); add(f'cpi{n}_{l}',0x11,0x03000000,cp(n,l,2))
open('nameslz','w').write(' '.join(x+'.gba' for x in names)); open('lz.inf','w').write('\n'.join(' '.join(map(str,x)) for x in L))
