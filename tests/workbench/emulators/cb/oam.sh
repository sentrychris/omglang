# oam.sh GAME SEED FRAME LINE
cd /tmp/w/cb; G=/tmp/roms/hbgb/$1.gb; ./solo_s $G $G $(($3+1)) oo/s r$2 r$2 99999 oam.a >/dev/null
python3 -I - $3 $4 <<'PY'
import sys
f,l=int(sys.argv[1]),int(sys.argv[2]); R=0x8000+160+127+0x4000+4
for g in (f-1,f):
    d=open('/tmp/w/cb/oam.a','rb').read()[g*R:(g+1)*R]
    o=d[0x8000:0x80A0]; print('n',g)
    for i in range(40):
        y,x,t,a=o[i*4:i*4+4]
        if y-16<=l<y: 
            v=d[0x8000+287:]; h=l-(y-16); 
            print(i,'y',y,'x',x,'t%02X'%t,'a%02X'%a,'row',h,'tile bytes',v[t*16:t*16+16].hex(' '))
PY
rm oam.a
