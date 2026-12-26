# lcount.sh NAME "script and words" [qemu options]: Linux, instructions counted between the lines now and over
o=/tmp/os/tryimg/$1; w=$2; shift 2; rm -f $o.cnt*; : > $o.log
timeout ${T:-100} qemu-system-x86_64 -cpu max -smp ${C:-1} -m 1024M -display none -monitor none -serial file:$o.log -drive format=raw,file=/tmp/os/tryimg/lin1.img -snapshot -no-reboot -plugin /tmp/os/plug/count.so,out=$o.cnt "$@" -kernel /tmp/os/lnx/w/vmlinuz -append "root=/dev/sda ro console=ttyS0 quiet nokaslr init=/usr/bin/bash KSYM=$KSYM SCRIPT=\"$w\" $KW -- /linit.sh" < /dev/null &
q=$!; for i in $(seq 900); do grep -aq "^now" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go
for i in $(seq 1800); do grep -aq "^over" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go; sleep 0.3; kill $q; wait $q 2>/dev/null; ls $o.cnt*
