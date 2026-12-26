# wild.sh ROUNDS SEED [qemu options]: the wild test on OMG OS
W=${W:-/tmp/os/after}; T=/tmp/os/real/tk; r=$1 s=$2; shift 2; cd $W
[ -n "$NB" ] || { { cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/os-net/uwild.omg; } > $T/uwild_all.omg; /tmp/os/term/bin/omg --build --raw $T/uwild_all.omg $T/uwild | grep -v built
/tmp/os/term/bin/omg tools/os/build_os.omg --add $T/uwild=bin/uwild $T/uwild.img > $T/uwild.build 2>&1 || { tail -5 $T/uwild.build; exit 1; }; }
o=/tmp/os/tun/w/wild.$s; ENDS="wild done" PRE=2 T=6000 bash /tmp/os/typed.sh $T/uwild.img.img ${S:-100} "$@" -- "uwild $r $s ${N:-3}" > $o.log 2>&1
grep "^\[TERM\] wild\|^\[TERM\] uwild\|PANIC\|FAULT\|\[KILL" $o.log | cut -c1-600 | head -${H:-12}
