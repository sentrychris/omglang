# both.sh PART...: the parts on Linux and OMG OS, each beside its own other side (there.sh)
cd /tmp/os/tun/vpn/r; P=$(echo $* | tr ' ' ,)
(T=${T:-60} ip netns exec vl bash /tmp/os/real/lin.sh $PWD/$1.l.log $P > $1.l 2>&1; tr -d '\r' < $1.l.log > $1.l.all) & (IMG=vpn T=${T:-60} ip netns exec vo bash /tmp/os/real/omg.sh $PWD/$1.o.log $P > $1.o 2>&1) & wait
expand $1.l | sed 's/ *$//' > $1.lc; expand $1.o | sed 's/ *$//' | grep "^real\|PANIC\|FAULT" > $1.oc
diff $1.lc $1.oc > $1.d; echo "$1: Linux $(wc -l < $1.lc), OMG OS $(wc -l < $1.oc), differ $(grep -c '^[<>]' $1.d)"
