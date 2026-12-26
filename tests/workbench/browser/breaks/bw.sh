# bw.sh HUNDRED [LINES]: one hundred in both; the pieces that differ
f=/tmp/w/psl/tests/browser/pages/js/${P:-breaks-wild}.html; o=/tmp/w/brk/bw$1
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js "$f#$1" 1500 > $o.a 2>&1) &
timeout 60 /tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 "$f#$1" 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > $o.b; wait
python3 - $o ${2:-10} <<'P'
import sys,re
def rd(f):
    d={};k=None
    for l in open(f,encoding='utf-8',errors='replace').read().split('\n'):
        m=re.match(r'(\d+) "',l)
        if m: k=m[1]; d[k]=[l]
        elif k and l.startswith('    '): d[k].append(l)
        elif l and not l.startswith('hundred'): print('??',l[:200])
    return d
a,b=rd(sys.argv[1]+'.a'),rd(sys.argv[1]+'.b')
bad=[k for k in a if a[k]!=b.get(k)]; print(len(a),'pieces',len(bad),'differ')
bad.sort(key=lambda k:len(a[k][0]))
for k in bad[:int(sys.argv[2])]:
    print(a[k][0]); 
    for x,y in zip(a[k][1:],b.get(k,['-']*9)[1:]):
        if x!=y: print('   C',x.strip()); print('   O',y.strip()); break
P
