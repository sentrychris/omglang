import numpy as np
A=np.memmap('/dev/shm/k/star-fortress.a',dtype='<u2').reshape(-1,160,240); B=np.memmap('/dev/shm/k/star-fortress.b',dtype='<u2').reshape(-1,160,240)
for f in range(197,206):
    for n,M in (('o',A),('m',B)):
        r=[]
        for y in range(0,40):
            x=np.nonzero((M[f,y]&0x3FF)>0x200)[0]; r.append(f'{x.min()}-{x.max()}' if len(x) else '.')
        print(f,n,' '.join(r))
