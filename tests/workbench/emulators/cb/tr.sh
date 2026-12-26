# tr.sh GAME SEED FROMCLOCK LONG -> oo/a.txt (ours) oo/b.txt (SameBoy)
cd /tmp/w/cb; G=/tmp/roms/hbgb/$1.gb; export FROM=$3 LONG=$4 NOCABLE=1; N=$(( ($3+$4)/70224+300 ))
./solo_t $G $G $N oo/s r$2 r$2 99999 oo/a.txt >/dev/null & TRACE=oo/b.txt ./refpair_x $G $G $N oo/t r$2 r$2 99999 >/dev/null; wait; wc -l oo/a.txt oo/b.txt | head -2
