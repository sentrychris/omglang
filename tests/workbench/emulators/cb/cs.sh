# cs.sh "GAME SEED FRAME" ... : contact sheet ours | SameBoy | difference -> cs.png
rm -rf csd; mkdir csd; export NOCABLE=1
printf '%s\n' "$@" | xargs -P3 -I{} bash -c 'set -- {}; G=/tmp/roms/hbgb/$1.gb; ./solo_n $G $G $(($3+1)) csd/$1.$3.z r$2 r$2 $3 >/dev/null; ./refpair_l $G $G $(($3+1)) csd/$1.$3.y r$2 r$2 $3 >/dev/null'
python3 -I - "$@" <<'PY'
import sys
from PIL import Image,ImageChops,ImageDraw
out=Image.new('RGB',(3*330,300*((len(sys.argv)-1+0)//1)),'gray')
W=len(sys.argv)-1
cols=2; rows=(W+1)//2
out=Image.new('RGB',(cols*500,rows*160),'gray'); d=ImageDraw.Draw(out)
for i,a in enumerate(sys.argv[1:]):
    g,s,f=a.split(); x=Image.open(f'csd/{g}.{f}.z.0.{f}.png').convert('RGB'); y=Image.open(f'csd/{g}.{f}.y.0.{f}.ppm').convert('RGB')
    m=ImageChops.difference(x,y).point(lambda v:255 if v>24 else 0)
    X=(i%2)*500; Y=(i//2)*160
    for k,p in enumerate((x,y,m)): out.paste(p,(X+k*164,Y+14))
    d.text((X,Y),a+' '+str(m.getbbox()),fill='white')
out.save('cs.png')
PY
