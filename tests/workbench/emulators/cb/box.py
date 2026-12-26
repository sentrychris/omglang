import sys
from PIL import Image,ImageChops
T,F,n=sys.argv[1:]; out=[]
for m in (0,1):
    for f in F.split(','):
        a=Image.open(f'{T}/p.{m}.{f}.png').convert('RGB'); b=Image.open(f'{T}/q.{m}.{f}.ppm').convert('RGB')
        d=ImageChops.difference(a,b).point(lambda v: 255 if v>24 else 0).convert('L').point(lambda v: 255 if v else 0)
        if d.getbbox():
            px=[(x,y) for y in range(144) for x in range(160) if d.getpixel((x,y))]; ys=sorted({y for x,y in px})
            out.append(f'{m}/{f}: {len(px)} x{min(x for x,y in px)}-{max(x for x,y in px)} lines {ys[:6]}{"..." if len(ys)>6 else ""}({len(ys)}) e.g. {a.getpixel(px[0])}/{b.getpixel(px[0])}')
print('==',n,len(out)); print('\n'.join(out[:3]))
