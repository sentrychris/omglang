# ocount.sh NAME "script and words" [qemu options]: the same on OMG OS (IMG)
o=/tmp/os/tryimg/$1; w=$2; shift 2; rm -f $o.cnt*
(W=${T:-90} T=${T:-90} bash /tmp/os/same1.sh ${IMG:-/tmp/os/tryimg/omg1.img} $o.log "/usr/bin/bash $w" "end" -cpu max -smp ${C:-1} -m 1024M -plugin /tmp/os/plug/count.so,out=$o.cnt "$@") &
q=$!; sleep 1; for i in $(seq 900); do grep -aq "TERM. now" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go
for i in $(seq 1800); do grep -aq "TERM. over" $o.log && break; kill -0 $q 2>/dev/null || break; sleep 0.05; done; touch $o.cnt.go; wait $q; ls $o.cnt*
