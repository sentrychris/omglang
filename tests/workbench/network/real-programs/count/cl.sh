# cl.sh PART: Linux, instructions counted between "real now" and "real over"
o=/tmp/os/tun/cnt/$1.l; rm -f $o.cnt*; : > $o.log
timeout ${T:-110} ip netns exec vl qemu-system-x86_64 -cpu max -smp ${C:-2} -m 1024M -display none -monitor none -serial file:$o.log -drive format=raw,file=/tmp/os/real/lin.img -snapshot -no-reboot -plugin /tmp/os/tun/cnt/count.so,out=$o.cnt -kernel /tmp/os/srv/vmlinuz -append "root=/dev/sda ro console=ttyS0 quiet nokaslr init=/usr/bin/bash KSYM=$KSYM PART=$1 -- /linit.sh" < /dev/null &
q=$!; for i in $(seq 1800); do grep -aq "^real now" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go
for i in $(seq 1800); do grep -aq "^real over" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go; sleep 0.5; kill $q; wait $q 2>/dev/null; ls $o.cnt*; grep -a "^real" $o.log
