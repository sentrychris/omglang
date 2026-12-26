# cmpshot.py OUT.png MODE ROM...: ours above, the reference below
import sys,subprocess,glob,os
from PIL import Image
o,m=sys.argv[1:3]; roms=[os.path.abspath(r) for r in sys.argv[3:]]
open('/tmp/w/gb/slist','w').write(''.join(f'{r};16;{m};/tmp/w/gb/s_{i}.ppm;-\n' for i,r in enumerate(roms)))
subprocess.run(['/tmp/w/gbt','/tmp/w/gb/slist'],stdout=subprocess.DEVNULL)
hw='dmg08' if m=='1' else 'cgb04c'
im=Image.new('RGB',(len(roms)*324,292*2),(200,0,200))
for i,r in enumerate(roms):
    a=Image.open(f'/tmp/w/gb/s_{i}.ppm').convert('RGB'); im.paste(a.resize((320,288),0),(i*324,0))
    p=[x for x in (r[:r.rindex('.')]+t+'.png' for t in ('_'+hw,'_dmg08_cgb04c')) if os.path.exists(x)]
    if p: im.paste(Image.open(p[0]).convert('RGB').resize((320,288),0),(i*324,292))
im.save(o)
if len(roms)==1:
    b=Image.open(p[0]).convert('L').load(); a=a.convert('L').load()
    for y in range(144):
        d=[x for x in range(160) if abs(a[x,y]-b[x,y])>60]
        if d: print(y,d[0],d[-1],len(d),'got',''.join('#' if a[x,y]<128 else '.' for x in range(d[0],min(160,d[0]+30))),'want',''.join('#' if b[x,y]<128 else '.' for x in range(d[0],min(160,d[0]+30))))
