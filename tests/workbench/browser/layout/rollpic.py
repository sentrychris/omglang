import sys
from PIL import Image,ImageChops
for n in sys.argv[1:]:
    a=Image.open(n+'-c.png').convert('RGB'); b=Image.open(n+'-o.png').convert('RGB').crop((0,42,500,400))
    d=ImageChops.difference(a,b).convert('L').point(lambda v:255 if v>12 else 0); print(d.histogram()[255])
