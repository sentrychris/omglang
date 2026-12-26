# build the raw program NAME only
W=${W:-/tmp/os/tcpc}; T=/tmp/os/real/tk; cd $W
for N in "$@"; do { cat tests/fixtures/os/rawlib.omg; F=tests/os-net/$N.omg; [ -f $F ] || F=tests/fixtures/os/$N.omg; tail -n +2 $F; } > $T/${N}_all.omg
[ -f $T/$N ] && unlink $T/$N; /tmp/os/term/bin/omg --build --raw $T/${N}_all.omg $T/$N | grep -v built; [ -x $T/$N ] || echo "no $N"; done
