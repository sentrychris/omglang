# many.sh FROM TO: hundreds FROM..TO, two at a time; how many pieces differ at all, and at widths other than 0
seq $1 $2 | xargs -P 2 -I{} bash /tmp/w/brk/bw.sh {} 0 > /tmp/w/brk/many.txt
python3 - $1 $2 <<'P'
import re,sys
al=0; real={}
for h in range(int(sys.argv[1]),int(sys.argv[2])+1):
    a=open(f'/tmp/w/brk/bw{h}.a',errors='replace').read().split('\n'); b=open(f'/tmp/w/brk/bw{h}.b',errors='replace').read().split('\n')
    k=''; bad=set(); nz=set()
    if len(a)!=len(b): print('hundred',h,'lines',len(a),len(b))
    for x,y in zip(a,b):
        m=re.match(r'(\d+) "',x)
        if m: k=m[1]
        elif x!=y:
            bad.add(k)
            if not x.strip().startswith('0px'): nz.add(k)
    al+=len(bad)
    if nz: real[h]=sorted(nz)
print('differ',al,'of them not only at width 0:',sum(map(len,real.values())),real)
P
