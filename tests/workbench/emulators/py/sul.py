import sys
exec(open('/tmp/w/py/sudiff.py').read().split("k=sys.argv")[0])
import collections
a=rd(sys.argv[1]); c=collections.Counter(k[1] for k in a); print(c.most_common(12))
g=collections.OrderedDict()
for k,v in a.items(): g.setdefault(k[0],[]).append('%s:%s/%s'%(k[1],v[0].lstrip('0'),v[1].lstrip('0')))
for t,v in g.items(): print(t,'|',' '.join(v)[:int(sys.argv[2])])
