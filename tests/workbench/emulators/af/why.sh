cd /tmp/w/af
for n in "$@"; do python3 -I ${GEN:-gen5.py} $n 1; ./ref3 1 r/$n.gba > ta; ./our3 1 r/$n.gba > tb
python3 -I - $n <<'P'
import sys
A=[l.split() for l in open('ta')][:24]; B=[l.split() for l in open('tb')][:24]
print(sys.argv[1],[(p,'r%d'%i,x,y) for p,(a,b) in enumerate(zip(A,B)) for i,(x,y) in enumerate(zip(a,b)) if x!=y][:4])
P
done
