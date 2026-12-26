# part.py OURS THEIRS LOG: are their pictures ours, but for some that they leave out?
import sys
a=open(sys.argv[1],'rb').read(); b=open(sys.argv[2],'rb').read()
sizes=[int(x) for l in open(sys.argv[3]) if l.startswith('sizes') for x in l.split()[1:]]
p=q=out=0
for n in sizes:
    if b[q:q+n]==a[p:p+n]: q+=n
    else: out+=1
    p+=n
if q!=len(b) or p!=len(a): print('DIFF'); sys.exit(1)
print('left out',out)
