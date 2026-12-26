import sys
n=sys.argv[1]; m=int(sys.argv[2]); w=int(sys.argv[3]) if len(sys.argv)>3 else 14
ops=[l.split() for l in open(n+'.ops')]; a=open(n+'.ref').read().split(); b=open(n+'.our').read().split()
i=0; L=[]; c=0; last=-99
for o in ops:
    if o[0] in 'BHWRSGL': L.append((o,a[i],b[i])); i+=1
    else: L.append((o,'',''))
for k,x in enumerate(L):
    if x[1]!=x[2]:
        if k-last<30: last=k; continue
        last=k; c+=1
        print('#',k,' | '.join(' '.join(y[0])+(' ='+y[1]+'/'+y[2] if y[1] else '') for y in L[max(0,k-w):k+1]))
        if c>=m: break
