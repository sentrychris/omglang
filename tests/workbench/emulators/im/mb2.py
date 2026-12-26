import struct,glob
fs=set(glob.glob('/tmp/roms/**/*.gba',recursive=True)+glob.glob('/tmp/w/**/*.gba',recursive=True))
from collections import Counter
c=Counter()
def look(d):
    n=len(d); g=lambda a: struct.unpack_from('<I',d,a)[0] if 0<=a<=n-4 else 0
    at=0xC0; w=g(at)
    if w>>24==0xEA: at=(at+8+(((w&0xFFFFFF)^0x800000)-0x800000)*4)
    ro=ra=0
    for p in range(at,at+0x200,4):
        w=g(p); vals=[w]
        if w&0xFF7F0000==0xE51F0000:
            o=w&0xFFF; vals.append(g(p+8+(o if w>>23&1 else -o)))
        for x in vals:
            ro+=0x080000C0<=x<0x0A000000; ra+=0x020000C0<=x<0x02000000+n
    return ro,ra
for f in sorted(fs):
    d=open(f,'rb').read(); n=len(d)
    if n>0x40000 or n<0xC4: continue
    ro,ra=look(d); c['n']+=1
    if ra and not ro: print(f,n,ro,ra)
print(c)
