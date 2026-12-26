import sys
from PIL import Image,ImageChops
out=[]
for g in sys.argv[1:]:
    first=None; rows=[]
    for f in range(5,1201,5):
        a=Image.open(f'v_{g}/p.0.{f}.png').convert('RGB'); b=Image.open(f'v_{g}/q.0.{f}.ppm').convert('RGB')
        m=ImageChops.difference(a,b).point(lambda v:255 if v>24 else 0).convert('L').point(lambda v:255 if v else 0); k=m.histogram()[255]
        if k: rows.append((f,k,m.getbbox()))
        if k and not first: first=(a,b,m)
    print(g,len(rows),rows[:6])
    if first: out.append(first)
W=Image.new('RGB',(3*164*2,148*2*len(out)))
for i,(a,b,m) in enumerate(out):
    for j,x in enumerate((a,b,m.convert('RGB'))): W.paste(x.resize((320,288),0),(j*328,i*296))
W.save('pic8.png')
