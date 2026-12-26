import struct,random
exec(open('gen.py').read().split("for n in (64,256,1024):")[0]); names.clear()
for n in (1,8,300):
    for sn,src in (('W',0x02000000),('I',0x03000100),('V',0x06004000),('R',S),('R1',S+0x02000000-0+0)):
        for f in (0,1):
            for w in (0,1): rom(f'ds{n}{sn}{"cf"[f]}{16<<w}',0x0B,src,W,n|f<<24|w<<26,0,rnd(4096))
            rom(f'df{n}{sn}{"cf"[f]}',0x0C,src,W,n|f<<24,0,rnd(4096))
open('namesds','w').write(' '.join(x+'.gba' for x in names))
