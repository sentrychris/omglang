# omg.sh NAME TAG SECONDS [qemu]: the program on OMG OS, compared with what Linux said
W=${W:-/tmp/os/tcpc}; T=/tmp/os/real/tk; N=$1 TAG=$2 S=$3; shift 3
cd $W; /tmp/os/term/bin/omg tools/os/build_os.omg --add $T/$N=bin/$N ${ADD:-} $T/$N.img > $T/$N.build 2>&1 || { tail -5 $T/$N.build; exit 1; }
PRE=${PRE:-4} T=${LINES_MOST:-6000} bash /tmp/os/typed.sh $T/$N.img.img $S "$@" -- "$N ${ARG:-}" > $T/$N.log 2>&1
grep "^\[TERM\] $TAG" $T/$N.log | sed 's/^\[TERM\] //' > $T/$N.o; grep "PANIC\|FAULT\|FAIL" $T/$N.log
wc -l < $T/$N.o; diff $T/$N.l $T/$N.o && echo same
