import sys,numpy as np
from PIL import Image
for n in sys.argv[3:]:
    a,b=[np.asarray(Image.open(f'{d}/{n}.ppm').convert('RGB')).astype(int) for d in sys.argv[1:3]]; d=np.abs(a-b).max(2)>18; ys,xs=np.nonzero(d); print(n,d.sum(), 'y',ys.min(),ys.max(),'x',xs.min(),xs.max(),[(int(y),int(x),'%02x%02x%02x'%tuple(a[y,x]),'%02x%02x%02x'%tuple(b[y,x])) for y,x in list(zip(ys,xs))[:4]]) if d.any() else print(n,'same')
