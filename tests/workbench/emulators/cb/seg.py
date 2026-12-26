src=open('/tmp/w/cb/off.py').read().split("n=int(sys.argv[1])")[0]
exec(src)
import collections
b=collections.OrderedDict()
for i,j,s in out:
    pc,r=s.split('@'); t,d=r.split(':'); b.setdefault(int(t)//70224,[]).append((pc,int(t),int(d)))
for k,v in b.items(): print(k,len(v),v[0],v[-1])
print(lost)
