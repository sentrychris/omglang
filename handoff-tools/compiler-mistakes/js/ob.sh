# ob.sh SEED COUNT [LINES]: differing cases of objects.js
cd /tmp/w/je; node /tmp/wa/tests/browser/node/objects.js $1 $2 > ob.js; node ob.js > a.txt 2>&1; timeout 60 ./en ob.js > b.txt 2>&1
python3 - "$3" <<'P'
import sys,re
n=int(sys.argv[1] or 20)
def rd(f):
    d={};k=None
    for l in open(f,errors='replace'):
        if l.startswith('== '): k=int(l[3:]); d[k]=[]
        elif k is not None: d[k].append(l.rstrip('\n'))
    return d
a,b=rd('/tmp/w/je/a.txt'),rd('/tmp/w/je/b.txt')
src=open('/tmp/w/je/ob.js').read()
bad=0
for k in a:
    if a[k]!=b.get(k):
        bad+=1
        if bad>n: continue
        m=re.search(r'^run\(%d, \(\) => \((.*)\), \[((?:.|\n)*?)\]\);$'%k,src,re.M)
        acts=m.group(2).split(',\n  ')
        i=0
        bb=b.get(k,[])
        while i<len(a[k]) and i<len(bb) and a[k][i]==bb[i]: i+=1
        print('---',k,m.group(1)); 
        for x in acts[:i]: print('     ',x)
        print('  >>>',acts[i] if i<len(acts) else 'END'); print('   node',a[k][i] if i<len(a[k]) else None); print('   here',bb[i] if i<len(bb) else None)
print(len(a),'cases',bad,'differ')
P
