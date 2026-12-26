# dd.py A B N [K]: records around the N-th instruction, both sides
import sys,numpy as np
d=np.dtype([('t','<u4'),('pc','<u2'),('r','u1',8),('ly','u1'),('dot','u1')]); a,b=[np.fromfile(f,dtype=d) for f in sys.argv[1:3]]; n=int(sys.argv[3]); k=int(sys.argv[4]) if len(sys.argv)>4 else 12
f=lambda x:'%8d %04x af %s bc %s de %s hl %s ly %d.%d'%(x['t'],x['pc'],x['r'][0:2].tobytes().hex(),x['r'][2:4].tobytes().hex(),x['r'][4:6].tobytes().hex(),x['r'][6:8].tobytes().hex(),x['ly'],x['dot']*4)
for i in range(n-k,n+3): print(i,f(a[i]),'|',f(b[i]),'' if (a[i]['r']==b[i]['r']).all() else '<<')
