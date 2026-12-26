# both.sh NAME TAG: the comparison program on Linux and on OMG OS (no network card) at the
# same time. Prints how many lines differ; the difference is in /tmp/os/tun/w/NAME.d
cd /tmp/os/real/tk; N=$1 TAG=$2; export W=${W:-/tmp/os/tcpc}
rm -f $N; bash lin.sh $N $TAG > /tmp/os/tun/w/$N.lin & L=$!
for t in $(seq 200); do [ -x $N ] && break; kill -0 $L 2>/dev/null || break; sleep 0.1; done; sleep 0.3
ENDS="$TAG done" PRE=${PRE:-2} bash omg.sh $N $TAG ${T:-60} -nic none > /tmp/os/tun/w/$N.om 2>&1
wait $L; sed -i 's/ *$//' $N.l
grep "PANIC\|FAULT" /tmp/os/tun/w/$N.om; diff $N.l $N.o > /tmp/os/tun/w/$N.d
echo "$N: Linux $(wc -l < $N.l), OMG OS $(wc -l < $N.o), lines that differ: $(grep -c '^[<>]' /tmp/os/tun/w/$N.d)"
