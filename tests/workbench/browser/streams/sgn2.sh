# sgn.sh SEED COUNT [KIND] [ONLY]: the same with node as the judge
f=/tmp/w/ev/sgn$1.html; sed "s/SEED = 1, COUNT = 40, ONLY = 0/SEED = $1, COUNT = $2, ONLY = ${4:-0}/; s/KIND = \"\"/KIND = \"$3\"/" /tmp/w/ev/sgen_tc.html > $f
{ echo 'globalThis.window = {}; process.on("unhandledRejection", e => window.onunhandledrejection({reason: e, preventDefault() {}}));'; sed '1d;/^<\/\?script>/d' $f; } > /tmp/w/ev/sgn.js
node /tmp/w/ev/sgn.js > /tmp/w/ev/na.txt 2>&1 & timeout 60 /tmp/w/svg/browser --console --dump --wait 9000 $f 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > /tmp/w/ev/nb.txt; wait; python3 - <<'P'
a=open('/tmp/w/ev/na.txt').read().split('\n'); b=open('/tmp/w/ev/nb.txt').read().split('\n')
A={l.split(':')[0]:l for l in a if l}; B={l.split(':')[0]:l for l in b if l}
bad=[k for k in A if A[k]!=B.get(k)]
from collections import Counter
print(len(A),'lines,',len(bad),'differ',Counter(k.split()[-1] for k in bad), 'of', Counter(k.split()[-1] for k in A))
bad.sort(key=lambda k:len(A[k]))
for k in bad[:3]:
    x=A[k].split('; '); y=(B.get(k) or 'none').split('; ')
    i=0
    while i<min(len(x),len(y)) and x[i]==y[i]: i+=1
    print(k,'| same:',' ; '.join(x[max(0,i-9):i])); print('   N:',' ; '.join(x[i:i+8])); print('   O:',' ; '.join(y[i:i+8]))
P
