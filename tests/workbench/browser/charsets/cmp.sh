cd /tmp/w/enc; NODE_PATH=$(npm root -g) node cmp.js $1 $2
for k in dec enc; do ./run $k $k.in > $k.got; paste $k.in $k.want $k.got > $k.all; python3 - $k <<'P'
import sys
k=sys.argv[1];a=open(k+'.in').read().split('\n');w=open(k+'.want').read().split('\n');g=open(k+'.got').read().split('\n')
bad=[i for i in range(len(a)-1) if i>=len(g) or w[i]!=g[i]]
print(k,len(a)-1,'lines',len(bad),'differ')
from collections import Counter
print(Counter(a[i].split('\t')[0] for i in bad))
for i in bad[:14]: print(a[i],'| want',w[i],'| got',g[i] if i<len(g) else '-')
P
done
