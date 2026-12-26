import struct
for n,rl in (('a',0xF000),('b',0xFFC0),('c',0xFC00),('d',0xF123)):
    d=bytearray(65536); d[0xB2]=0x96
    # the program begins at 0x100, mGBA wants a branch at the entry
    struct.pack_into('<I',d,0,0xEA00003E)
    for i,w in enumerate((0xE3A04000,0xE3A05404,0xE2855C01,0xE3A07403,0xE59F6008,0xE5856000,0xE2844001,0xEAFFFFFD,0x00C00000|rl)): struct.pack_into('<I',d,0x100+4*i,w)
    for i,w in enumerate((0xE1D510B0,0xE0C710B2,0xE2850C01,0xE3A02008,0xE1C020B2,0xE12FFF1E)): struct.pack_into('<I',d,0x80+4*i,w)
    open(f'irq{n}.gba','wb').write(d)
