import struct,random
exec(open('gen.py').read().split("for n in (64,256,1024):")[0]); names.clear()
for n in (1,4,16,300):
    for dn,dst in (('w',W),('v',V),('i',I)):
        for f in (0,1):
            for w in (0,1): rom(f'cs{n}{dn}{"cf"[f]}{16<<w}',0x0B,S,dst,n|f<<24|w<<26,0,rnd(4096))
            rom(f'cf{n}{dn}{"cf"[f]}',0x0C,S,dst,n|f<<24,0,rnd(4096))
for k,(a,b) in enumerate(((1,1),(100,7),(7,100),(0x7fffffff,3),(-100&0xffffffff,7),(5,0),(0,5))): rom(f'div{k}',6,a,b,0,0,b''); rom(f'diva{k}',7,b,a,0,0,b'')
for k,a in enumerate((0,1,2,100,65536,0x7fffffff,0xffffffff,0x40000000)): rom(f'sq{k}',8,a,0,0,0,b'')
for k,a in enumerate((0,1,0x1000,0x4000,0xffffc000,0xfffff000)): rom(f'at{k}',9,a,0,0,0,b'')
for k,(a,b) in enumerate(((0,0),(1,0),(0,1),(100,50),(50,100),(0xffffff00,20),(20,0xffffff00),(0xffffff00,0xfffffff0))): rom(f'a2{k}',10,a,b,0,0,b'')
open('namescs','w').write(' '.join(x+'.gba' for x in names))
