# sn.sh GAME SEED FRAMES [STAY] : where memory differs first
cd /tmp/w/cb; G=/tmp/roms/hbgb/$1.gb; T=sn_$1; ./solo_s $G $G $3 oo/s r$2 r$2 99999 $T.a >/dev/null & SNAP=$T.b NOCABLE=1 ./refpair_s $G $G $3 oo/t r$2 r$2 99999 >/dev/null; wait; echo "== $1"; python3 -I sn.py $T.a $T.b ${4:-3}; rm $T.a $T.b
