# still.sh NAME TAG ENDS SECONDS RUNS: the image that omg.sh has built, RUNS times at once, on machines that stand still
T=/tmp/os/real/tk; export PATH=/tmp/os/tun/stops:$PATH
for i in $(seq $5); do ( o=/tmp/os/tun/w/still.$1.$i; cp $T/$1.img.img $o.img; ENDS="$3" PRE=6 T=6000 bash /tmp/os/typed.sh $o.img $4 -- "$1" > $o.log 2>&1; grep "^\[TERM\] $2" $o.log | sed 's/^\[TERM\] //' > $o.o; echo "$1 $i: $(wc -l < $o.o) lines, $(diff $T/$1.l $o.o | grep -c '^[<>]') different"; unlink $o.img ) & done; wait
