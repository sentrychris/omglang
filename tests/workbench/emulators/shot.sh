#!/bin/bash
# shot.sh OUT.png MODE FRAMES ROM...  (MODE 0 as is, 1 DMG, 2 GBC): the screens side by side
o=$1; m=$2; n=$3; shift 3; rm -f /tmp/w/gb/s_*.ppm; i=0; : > /tmp/w/gb/slist
for r in "$@"; do echo "$r;$n;$m;/tmp/w/gb/s_$i.ppm;-" >> /tmp/w/gb/slist; i=$((i+1)); done
/tmp/w/gbt /tmp/w/gb/slist | sed 's/.*;\(.*;.*;.*;.*;.*\)$/\1/' | cut -c1-200
python3 -I - $o $i <<'P'
import sys
from PIL import Image
n=int(sys.argv[2]); W=min(n,4); H=(n+W-1)//W; im=Image.new('RGB',(W*324,H*292),(200,0,200))
for i in range(n): im.paste(Image.open('/tmp/w/gb/s_%d.ppm'%i).resize((320,288),0),(i%W*324,i//W*292))
im.save(sys.argv[1])
P
