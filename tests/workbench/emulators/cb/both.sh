# both.sh GAME SEED : the same in both, and how many dots are the same
g=$1 s=$2; G=/tmp/roms/hbgb/$g.gb; F=200,500,800,1100,1400
timeout 100 ./pair $G $G 1401 o/p.$g.$s r$s r$((s+100)) $F > o/p.$g.$s.txt 2>&1; timeout 100 ./refpair $G $G 1401 o/q.$g.$s r$s r$((s+100)) $F > o/q.$g.$s.txt
python3 -I - $g $s $F o/p.$g.$s.txt o/q.$g.$s.txt <<'PY'
import sys
from PIL import Image
g,s,F=sys.argv[1:4]; out=[]
for m in (0,1):
    for f in F.split(','):
        a=Image.open(f'o/p.{g}.{s}.{m}.{f}.png').convert('RGB').tobytes(); b=Image.open(f'o/q.{g}.{s}.{m}.{f}.ppm').convert('RGB').tobytes()
        n=sum(max(abs(a[i+k]-b[i+k]) for k in range(3))<=24 for i in range(0,len(a),3)); out.append(n*100//(len(a)//3))
import re
t=re.findall(r'(\d+) transfers',open(sys.argv[4]).read()); print(g,s,out,'ours',t,open(sys.argv[5]).read().strip())
PY
