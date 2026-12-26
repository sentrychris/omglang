import sys
from PIL import Image, ImageDraw
names=sys.argv[2:]
W=600
rows=[]
for n in names:
    a=Image.open(f'out/{n}.png').convert('RGB'); b=Image.open(f'chr/{n}.png').convert('RGB')
    a=a.resize((W,a.height*W//a.width)); b=b.resize((W,b.height*W//b.width)); rows.append((n,a,b))
H=sum(max(a.height,b.height)+6 for _,a,b in rows)
s=Image.new('RGB',(2*W+6,H),'red'); y=0
for n,a,b in rows:
    s.paste(a,(0,y)); s.paste(b,(W+6,y)); y+=max(a.height,b.height)+6
s.save(sys.argv[1])
