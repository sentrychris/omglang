# cmp.sh SEED COUNT gb|gbc [BIN]
cd /tmp/w/dma; rm -rf r; mkdir r; python3 -I ${GEN:-gen.py} $1 $2 $3; export B=${4:-/tmp/w/cb/solo_n} NOCABLE=1 F=$(seq -s, 6 25)
ls r/*.gb | sort -V | xargs -P4 -I{} sh -c '$B {} {} 26 {}.a "" "" $F >/dev/null; /tmp/w/cb/refpair_l {} {} 26 {}.b "" "" $F >/dev/null'
python3 -I - $F <<'PY'
import sys,glob
from PIL import Image,ImageChops
F=sys.argv[1].split(','); same=n=0; bad=[]
for r in sorted(glob.glob('r/*.gb')):
    for f in F:
        a=Image.open(f'{r}.a.0.{f}.png').convert('RGB'); b=Image.open(f'{r}.b.0.{f}.ppm').convert('RGB'); n+=1
        m=ImageChops.difference(a,b).point(lambda v:255 if v>24 else 0).convert('L').point(lambda v:255 if v else 0)
        k=m.histogram()[255]
        if k: bad.append((r[2:],f,k,m.getbbox()))
        else: same+=1
print(same,'of',n,'the same')
for b in bad[:8]: print(b)
PY
