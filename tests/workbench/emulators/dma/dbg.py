# dbg.py ROM FRAME LINE : dots of one line, ours and SameBoy
import sys
from PIL import Image
r,f,l=sys.argv[1],sys.argv[2],int(sys.argv[3])
a=Image.open(f'r/{r}.a.0.{f}.png').convert('RGB'); b=Image.open(f'r/{r}.b.0.{f}.ppm').convert('RGB')
c={}
def s(im): return ''.join(c.setdefault(im.getpixel((x,l)) if max(im.getpixel((x,l)))>=0 else 0,chr(97+len(c))) for x in range(160))
def q(im): return ''.join('.:+#'[3-im.getpixel((x,l))[0]//80] for x in range(160))
print(q(a)); print(q(b)); print(''.join('^' if max(abs(p-q) for p,q in zip(a.getpixel((x,l)),b.getpixel((x,l))))>24 else ' ' for x in range(160)))
