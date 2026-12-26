import collections,re
D=collections.OrderedDict()
for l in open('/tmp/w/gb/fails.txt').read().split('\n'):
    if not l: continue
    k,p,w=l.split('  ',2)
    if k.startswith('gambatte'): key=(k,'/'.join(p.split('/')[1:-1]))
    else: key=(k,'')
    D.setdefault(key,[]).append(p.split('/')[-1]+' '+w[:40])
import sys
if len(sys.argv)>1:
    for (k,d),v in D.items():
        for x in v:
            if sys.argv[1] in k+' '+d+'/'+x: print(k[:12],d,x)
else: print('  '.join('%s/%s %d'%(k,d,len(v)) for (k,d),v in D.items()))
