import sys
T,F,n=sys.argv[1:]; out=[]
import zlib,struct
from PIL import Image,ImageChops
for m in (0,1):
    for f in F.split(','):
        try: a=Image.open(f'{T}/p.{m}.{f}.png').convert('RGB'); b=Image.open(f'{T}/q.{m}.{f}.ppm').convert('RGB')
        except Exception as e: out.append('?'); continue
        d=ImageChops.difference(a,b).point(lambda v: 255 if v>24 else 0).convert('L').point(lambda v: 255 if v else 0)
        out.append(d.histogram()[255])
print(n,'SAME' if not any(out) else 'DIFF',*out,flush=True)
