# rr.sh SEED REGEX [SEED REGEX...]: cut each down while a line that fits the expression differs (at once, 40 s)
cd /tmp/w/shd/r; ids=""; while [ -n "$1" ]; do ids="$ids $1"; (WANT="$2" SECS=${SECS:-38} STEPS= L=16 bash red.sh $1 > rd$1.txt 2>&1) & shift 2; done; wait
for i in $ids; do sed 's/<script>const ROOTS=\[\],as=Element.prototype.attachShadow;<\/script>//' rd$i.txt | cut -c1-${W:-430}; done
