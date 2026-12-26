import sys,glob
from PIL import Image
pre,shots=sys.argv[1],sys.argv[2].split(',')
rows=[[Image.open(f'{pre}.{m}.{s}.png') for s in shots] for m in (0,1)]
w,h=rows[0][0].size
im=Image.new('RGB',((w+4)*len(shots),(h+4)*2),(255,0,255))
for y,r in enumerate(rows):
    for x,i in enumerate(r): im.paste(i.convert('RGB'),(x*(w+4),y*(h+4)))
im.save(sys.argv[3])
