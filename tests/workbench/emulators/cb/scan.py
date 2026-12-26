import glob,os
for f in sorted(glob.glob('/tmp/roms/**/*.gb*',recursive=True)):
    b=open(f,'rb').read()
    if len(b)<0x150 or not b[0x143]&0x80: continue
    n=0; i=b.find(b'\xe0\x02')
    while i>=0:
        w=b[max(0,i-8):i]
        if b'\x3e\x83' in w or b'\x3e\x03' in w or b'\x3e\x82' in w: n+=1
        i=b.find(b'\xe0\x02',i+1)
    if n: print(n,os.path.basename(f))
