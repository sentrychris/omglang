# near.py [N]: the instructions around the place where the two traces part
import sys
exec(open('/tmp/w/cb/off.py').read().split("ka=")[0])
ka=[' '.join(x[:6]) for x in a]; kb=[' '.join(x[:6]) for x in b]
i=j=0
while ka[i]!=kb[j]:
    if int(a[i][-1])<int(b[j][-1]): i+=1
    else: j+=1
while i<len(a) and j<len(b) and ka[i]==kb[j]: i+=1; j+=1
N=int(sys.argv[1]) if len(sys.argv)>1 else 6
for k in range(-N,5): print(' '.join(a[i+k][:14]),'|',' '.join(b[j+k][:14]))
