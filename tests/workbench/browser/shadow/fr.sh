# fr.sh SEED STEP REGEX [...]: freeze, then cut down (at once)
cd /tmp/w/shd/r; export NODE_PATH=$(npm root -g); ids=""; while [ -n "$1" ]; do ids="$ids f$1"; node ../freeze.js $1 $2 o/f$1.html; (WANT="$3" SECS=${SECS:-35} STEPS=0 L=16 bash red.sh f$1 > rdf$1.txt 2>&1) & shift 3; done; wait
for i in $ids; do cut -c1-${W:-430} rd$i.txt; done
