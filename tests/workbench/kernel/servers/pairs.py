# pairs.py IMG MONLOG PROC: what the other processor does while one is in PROC
import sys,struct,bisect,re,collections
d=open(sys.argv[1],'rb').read(4<<20); e=0
while True:
    e=d.index(b'OMGNAMES',e+1); n,size=struct.unpack('<QQ',d[e-16:e])
    if 0<n<20000 and 4*n<size<1<<20: break
t=e+8-size; starts=struct.unpack('<%dI'%n,d[t:t+4*n]); names=d[t+4*n:e-16].split(b'\0')
def nm(a):
    if 0x400000100000<=a<0x400000300000: return names[bisect.bisect_right(starts,a-0x400000100000)-1].decode()
    return '(program)'
v=[nm(int(m[1],16)) for m in re.finditer(r'RIP=([0-9a-f]+)',open(sys.argv[2],errors='replace').read())]
for want in sys.argv[3:]:
    c=collections.Counter(); k=0
    for i in range(0,len(v)-1,2):
        for a,b in ((v[i],v[i+1]),(v[i+1],v[i])):
            if a==want: c[b]+=1; k+=1
    print(want,k); print('  '+', '.join('%s %d'%x for x in c.most_common(28)))
