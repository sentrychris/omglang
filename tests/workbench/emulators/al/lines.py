# lines.py BIN CASE: DISPCNT of each line and how many dots differ between two pictures files
import sys,struct
import numpy as np
size=2564+0x60+2048+98304+76800
def pic(f,k): d=open(f,'rb').read()[k*size:(k+1)*size]; return d,np.frombuffer(d[-76800:],'<u2').reshape(160,240)
k=int(sys.argv[3]); d,a=pic(sys.argv[1],k); _,b=pic(sys.argv[2],k); t=struct.unpack_from('<160H',d,4); v=[d[2564]|d[2565]<<8]+list(t)
o=[]
for y in range(160):
    e=((a[y]&31).astype(int)-(b[y]&31)); n=int((abs(e)>1).sum()); w=int((a[y]==0x7fff).sum())
    o.append('%d:%x%s%s'%(y,v[y],'*%d'%n if n else '','W' if w==240 else ''))
print(' '.join(x for y,x in enumerate(o) if '*' in x or y==0 or v[y]!=v[y-1] or 'W' in x)[:int(sys.argv[4]) if len(sys.argv)>4 else 1500])
