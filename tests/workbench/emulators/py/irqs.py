import sys,numpy as np
d=np.dtype([('t','<u4'),('pc','<u2'),('r','u1',10)])
for f in sys.argv[2:]:
    a=np.fromfile(f,dtype=d); v=int(sys.argv[1],16); m=a[a['pc']==v]['t'][:12]; print(f,list(m))
