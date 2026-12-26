import sys,struct,bisect,re,collections
d=open(sys.argv[1],'rb').read(4<<20); e=0
while True:
    e=d.index(b'OMGNAMES',e+1); n,size=struct.unpack('<QQ',d[e-16:e])
    if 0<n<20000 and 4*n<size<1<<20: break
t=e+8-size; starts=struct.unpack('<%dI'%n,d[t:t+4*n]); names=d[t+4*n:e-16].split(b'\0')
c=collections.Counter(); per=collections.Counter(); total=0
for m in re.finditer(r'RIP=([0-9a-f]+)',open(sys.argv[2],errors='replace').read()):
    a=int(m[1],16); total+=1
    if 0x400000100000<=a<0x400000300000:
        i=bisect.bisect_right(starts,a-0x400000100000)-1; c[names[i].decode()]+=1
    else: c['(program)']+=1
print(total,'samples')
for k,v in c.most_common(int(sys.argv[3]) if len(sys.argv)>3 else 32): print('%5.1f%%  %s'%(100*v/total,k))
