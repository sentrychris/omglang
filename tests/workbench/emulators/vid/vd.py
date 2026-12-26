import sys
import numpy as np
def ppm(p): d=open(p,'rb').read(); return np.frombuffer(d[-115200:],np.uint8).reshape(160,240,3).astype(int)
for t in range(7):
    a=ppm(f'/tmp/w/vid/t{t}.a.ppm')[:144]; b=ppm(f'/tmp/w/vid/t{t}.b.ppm')[:144]; e=(abs(a-b).max(2)>8); r=[y for y in range(144) if e[y].any()]
    print(t,int(e.sum()),'dots differ, lines',r[:40])
