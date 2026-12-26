# co.sh PART: the same on OMG OS (IMG)
o=/tmp/os/tun/cnt/$1.o; rm -f $o.cnt*; : > $o.log
(W=${T:-100} T=$((${T:-100}+10)) ip netns exec vo bash /tmp/os/srv/typed.sh /tmp/os/real/${IMG:-vpn}.img $o.log "/usr/bin/bash /real.sh $1" "real done" -cpu max -smp ${C:-2} -m 1024M -plugin /tmp/os/tun/cnt/count.so,out=$o.cnt) &
q=$!; sleep 1; for i in $(seq 1800); do grep -aq "TERM. real now" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go
for i in $(seq 1800); do grep -aq "TERM. real over" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go; wait $q; ls $o.cnt*; tr -d '\r' < $o.log | grep -a "^\[TERM\] real\|FAULT\|PANIC"
