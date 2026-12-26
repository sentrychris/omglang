import sys,re,subprocess,collections
def rd(p):
    t='';d=collections.OrderedDict()
    for l in subprocess.run(['strings','-n','5',p],capture_output=True,text=True).stdout.split('\n'):
        if ' test: ' in l: t=l.split(' test: ')[1]; continue
        m=re.match(r'(.*?): Got\s+(\S+) vs\s+(\S+): FAIL',l)
        if m: d[(t,m[1])]=(m[2],m[3])
    return d
k=sys.argv[1]; a=rd('/tmp/w/su/%s.sav'%k); b=rd('/tmp/w/sr/%s.sav'%k)
print('ours only',len([x for x in a if x not in b]),'both',len([x for x in a if x in b]),'same value',len([x for x in a if x in b and a[x]==b[x]]),'mgba only',len([x for x in b if x not in a]))
c=collections.Counter(x[1] for x in a if x not in b); print('ours only by',c.most_common(20)); c=collections.Counter(x[1] for x in b); print('mgba by',c.most_common(20))
g=collections.OrderedDict()
for x in a:
    if x not in b: g.setdefault(x[0],[]).append('%s:%s/%s'%(x[1].replace('Thumb','T').replace('ARM','A').replace('/ROM','').replace('/',''),*a[x]))
for t,v in g.items(): print(t,'|',' '.join(v)[:230])
