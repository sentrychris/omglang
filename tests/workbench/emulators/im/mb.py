import sys,struct,glob
for f in sorted(glob.glob('/tmp/roms/**/*.gba',recursive=True)+glob.glob('/tmp/w/bc/*.gba')+glob.glob('/tmp/w/**/*.gba',recursive=True)):
    d=open(f,'rb').read(); n=len(d)
    if n>0x40000 or n<0xC4: continue
    w=struct.unpack_from(f'<{n//4}I',d,0)
    ro=sum(0x080000C0<=x<0x08000000+n for x in w); ra=sum(0x020000C0<=x<0x02000000+n for x in w)
    if ra>=2 and ra>ro: print(f,n,ro,ra)
