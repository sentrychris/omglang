#!/bin/bash
# fg.sh SEED COUNT [KIND] [ONLY]: cases at random for both browsers; what differs, by the first step that does
sed "s/SEED = 1, COUNT = 100, KIND = \"\", ONLY = -1/SEED = $1, COUNT = $2, KIND = \"$3\", ONLY = ${4:--1}/" /tmp/w/ev/fgen.html > /tmp/w/ev/fcase.html
bash /tmp/w/post/two.sh /tmp/w/ev/fcase.html 0 > /dev/null
python3 -I - <<'PY'
import collections
a=open('/tmp/w/idl/qa.txt').read().split('\n'); b=open('/tmp/w/idl/qb.txt').read().split('\n')
n=0; seen=collections.Counter(); shown=0
for x,y in zip(a,b):
    if x!=y:
        n+=1
        p=x.split(' ;; '); q=y.split(' ;; ')
        i=next((i for i in range(min(len(p),len(q))) if p[i]!=q[i]), min(len(p),len(q)))
        kind=x.split(' ')[1]; seen[kind]+=1
        if seen[kind]<=3 and shown<14:
            shown+=1
            print(p[0][:300]); print('  C',(p+['-'])[i][:420]); print('  O',(q+['-'])[i][:420])
print(len(a),'and',len(b),'lines,',n,'differ',dict(seen))
PY
