# u3.sh SEED COUNT: Chromium, Node and ours; only where both others agree against ours
export NODE_PATH=$(npm root -g); cd /tmp/w/idl
node tool/con.js "/tmp/w/urls/ug.html#$1,$2" 2500 > q1.txt &
timeout 60 /tmp/w/svg/browser --console --dump --wait 2500 "file:///tmp/w/urls/ug.html#$1,$2" 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > q3.txt &
node /tmp/w/urls/un.js $1 $2; cp qa.txt q2.txt; wait
python3 - $3 <<'P'
import re,sys
def load(f):
    d={};k=None
    for l in open(f,encoding='utf-8'):
        l=l.rstrip('\n')
        m=re.match(r'(\d+) ',l)
        if m: k=int(m[1]); d[k]=[l]
        elif k is not None: d[k].append(l)
    return d
a,b,c=[load('/tmp/w/idl/q%d.txt'%i) for i in (1,2,3)]
n=0
print(len(a),len(b),len(c),'differ from Chromium',sum(a.get(k)!=c.get(k) for k in a),'from Node',sum(b.get(k)!=c.get(k) for k in b))
for k in b:
    if a.get(k)==b[k]!=c.get(k):
        n+=1
        if n<=int(sys.argv[1]):
            for x,y in zip(a[k],c.get(k,['']*99)):
                if x!=y: print('B',x[:330]); print('O',y[:330]); break
print(n,'where both agree against ours')
P
