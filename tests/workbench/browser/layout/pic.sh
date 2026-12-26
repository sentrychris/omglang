# pic.sh FILE.html W H [ZOOM]: Chromium, ours and what differs, side by side in /tmp/w/geo/pic.png
cd /tmp/w/geo; node pic.js $1 /tmp/w/geo/pc.png $2 $3 & /tmp/w/svg/browser --size $(($2+12))x$(($3+42)) --screenshot /tmp/w/geo/po.png $1 >/tmp/w/geo/po.log 2>&1; wait
python3 - $2 $3 ${4:-1} <<'P'
import sys
from PIL import Image,ImageChops
w,h,z=map(int,sys.argv[1:]); a=Image.open('/tmp/w/geo/pc.png').convert('RGB').crop((0,0,w,h)); b=Image.open("/tmp/w/geo/po.png").convert("RGB").crop((0,42,w,h+42))
d=ImageChops.difference(a,b).convert('L').point(lambda v:255 if v>24 else 0); print('pixels that differ',d.histogram()[255])
o=Image.new('RGB',(w*3+20,h),'gray'); o.paste(a,(0,0)); o.paste(b,(w+10,0)); o.paste(d,(2*w+20,0)); o.resize((o.width*z,o.height*z),0).save('/tmp/w/geo/pic.png')
P
