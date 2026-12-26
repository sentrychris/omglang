# first.sh GAME SEED FROM TO : the first pictures that differ
G=/tmp/roms/hbgb/$1.gb; F=$(seq -s, $3 $4); rm -f oo/[zy].*; ./solo_n $G $G $(($4+1)) oo/z r$2 r$2 $F >/dev/null; NOCABLE=1 ./refpair_l $G $G $(($4+1)) oo/y r$2 r$2 $F >/dev/null
python3 -I - $3 $4 <<'PY'
import sys
from PIL import Image,ImageChops
a,b=map(int,sys.argv[1:]); d=[]
for f in range(a,b+1):
    x=Image.open(f'/tmp/w/cb/oo/z.0.{f}.png').convert('RGB'); y=Image.open(f'/tmp/w/cb/oo/y.0.{f}.ppm').convert('RGB')
    n=sum(1 for p in ImageChops.difference(x,y).getdata() if max(p)>24)
    if n: d.append((f,n))
print(d[:20])
PY
