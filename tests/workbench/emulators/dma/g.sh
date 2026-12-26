# g.sh GAME SEED FRAME LINE : register writes and differing fetches of a line of a game
cd /tmp/w/dma; G=/tmp/roms/hbgb/$1.gb; N=$(($3+2))
./d/solo $G $G $N /tmp/w/cb/oo/y r$2 r$((${2}+100)) 9999 | grep "^$3 .* line $4 " > ../cb/oo/g1; (cd ../cb; DBG=1 DBG3=1 NOCABLE=1 ./refpair_y $G $G $N oo/y r$2 r$(($2+100)) 9999 | grep "^$3 .* line $4 " > oo/g2)
grep -v fetch ../cb/oo/g1 | cut -c1-110; echo --; grep -v fetch ../cb/oo/g2|cut -c1-110
f() { grep fetch $1 | cut -d' ' -f5- |sed 's/true/1/g;s/false/0/g' | grep -v "st 6"; }
paste -d'|' <(f ../cb/oo/g1) <(f ../cb/oo/g2) | awk -F'|' '{a=$1;b=$2;sub(/addr.*/,"",a);sub(/addr.*/,"",b); if(a!=b){ if(!k) print p; k=1; print; if(++n>'${5:-6}') exit} else k=0; p=$0}'
