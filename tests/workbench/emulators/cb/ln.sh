# ln.sh GAME SEED FRAME LINEHEX [side0] : code while this line is drawn, with the pictures' dots
cd /tmp/w/cb; bash tr.sh $1 $2 $((70224*$3)) 70224 >/dev/null; python3 -I - $1 $4 <<'PY'
import sys
g,l=sys.argv[1:3]; d=open(f'/tmp/roms/hbgb/{g}.gb','rb').read()
b=[x.split() for x in open('oo/b.txt')]; a=[x.split() for x in open('oo/a.txt')]
print('ref'); 
k=[x for x in b if x[7]==l]
for x in k[:40]:
    pc=int(x[0],16); print(' '.join(x[:13]),int(x[-1])-int(k[0][-1]),d[pc:pc+3].hex() if pc<0x4000 else '')
k=[x for x in a if x[7]==l]
print('ours',len(k)); 
for x in k[:3]: print(' '.join(x))
PY
