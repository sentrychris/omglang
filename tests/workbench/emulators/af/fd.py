import sys
# only instructions outside of the ROM: the random blocks themselves
A=[l.split() for l in open('/tmp/w/af/ta') if l[0]=='0' and l[1] in '23']; B=[l.split() for l in open('/tmp/w/af/tb') if l[0]=='0' and l[1] in '23']
for i,(x,y) in enumerate(zip(A,B)):
    if x!=y:
        d=[k for k in range(16) if x[k]!=y[k]]
        print('line',i,'pc',x[0],y[0],'differs in',['r%d'%(k-1) if k else 'pc' for k in d]); print(' '.join(A[i-1])); print(' '.join(x)); print(' '.join(y)); break
else: print('single steps: same',len(A),len(B))
