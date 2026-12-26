import sys
from PIL import Image,ImageDraw
# sheet.py out.png cols w label:file ...
out,cols,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); items=sys.argv[4:]
ims=[]
for it in items:
    l,f=it.split(':',1)
    try: im=Image.open(f).convert("RGB")
    except Exception: im=Image.new("RGB",(240,160),(80,0,0))
    im=im.resize((w,w*im.height//im.width)); ims.append((l,im))
h=max(i.height for _,i in ims)+12; rows=(len(ims)+cols-1)//cols
s=Image.new("RGB",(cols*(w+4),rows*h),(40,40,60)); d=ImageDraw.Draw(s)
for k,(l,im) in enumerate(ims):
    x,y=(k%cols)*(w+4),(k//cols)*h; d.text((x+2,y),l,fill=(255,255,0)); s.paste(im,(x,y+11))
s.save(out)
