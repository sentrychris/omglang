# sg.sh SEED COUNT [KIND] [ONLY]
f=/tmp/w/ev/sg$1.html; sed "s/SEED = 1, COUNT = 40, ONLY = 0/SEED = $1, COUNT = $2, ONLY = ${4:-0}/; s/KIND = \"\"/KIND = \"$3\"/" /tmp/w/ev/sgen.html > $f
bash /tmp/w/post/two.sh $f 0 > /dev/null; python3 - <<'P'
a=open('/tmp/w/idl/qa.txt').read().split('\n'); b=open('/tmp/w/idl/qb.txt').read().split('\n')
A={l.split(':')[0]:l for l in a if l}; B={l.split(':')[0]:l for l in b if l}
bad=[k for k in A if A[k]!=B.get(k)]
from collections import Counter
print(len(A),'lines,',len(bad),'differ',Counter(k.split()[-1] for k in bad), 'of', Counter(k.split()[-1] for k in A))
bad.sort(key=lambda k:len(A[k]))
for k in bad[:3]:
    x=A[k].split('; '); y=(B.get(k) or 'none').split('; ')
    i=0
    while i<min(len(x),len(y)) and x[i]==y[i]: i+=1
    print(k,'| same:',' ; '.join(x[max(0,i-9):i])); print('   C:',' ; '.join(x[i:i+8])); print('   O:',' ; '.join(y[i:i+8]))
P
