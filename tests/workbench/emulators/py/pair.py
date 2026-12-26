# pair.py OUT A B NAME.SHOT...: ours, reference and difference side by side
import sys,numpy as np
from PIL import Image
o=[]
for n in sys.argv[4:]:
    a,b=[np.asarray(Image.open(f'{d}/{n}.ppm').convert('RGB')) for d in sys.argv[2:4]]; d=((a.astype(int)-b).__abs__().max(2)>18); e=np.where(d[...,None],255,a//4).astype('uint8'); o.append(np.concatenate([a,b,e],1))
w=[np.concatenate(o[i:i+2]+[np.zeros_like(o[0])]*(2-len(o[i:i+2])),1) for i in range(0,len(o),2)]
Image.fromarray(np.concatenate(w,0)).save(sys.argv[1])
