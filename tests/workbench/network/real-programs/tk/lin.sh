# lin.sh NAME TAG: build tests/os-net/NAME.omg and run it on Linux
W=${W:-/tmp/os/tcpc}; T=/tmp/os/real/tk; N=$1 TAG=$2
cd $W; { cat tests/fixtures/os/rawlib.omg; F=tests/os-net/$N.omg; [ -f $F ] || F=tests/fixtures/os/$N.omg; tail -n +2 $F; } > $T/${N}_all.omg
[ -f $T/$N ] && unlink $T/$N; /tmp/os/term/bin/omg --build --raw $T/${N}_all.omg $T/$N | grep -v built; [ -x $T/$N ] || exit 1
cat > $T/lr_$N.sh <<X
/bin/busybox ip link set lo up
${PRE_L:-:}
cd /tmp; /t/$N ${ARG:-}
X
bash /tmp/os/linux/run.sh $T/lr_$N.sh $T/$N -- -nic none ${LQ:-} > $T/$N.raw
grep "^$TAG" $T/$N.raw > $T/$N.l; wc -l < $T/$N.l
