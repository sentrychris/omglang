import sys
from PIL import Image
a,b,F,out=sys.argv[1:]; F=F.split(',')
im=Image.new('RGB',(len(F)*164,4*148),(255,0,255))
for r,(p,e,m) in enumerate(((a,'png',0),(b,'ppm',0),(a,'png',1),(b,'ppm',1))):
    for c,f in enumerate(F): im.paste(Image.open(f'{p}.{m}.{f}.{e}').convert('RGB'),(c*164,r*148))
im.save(out)
