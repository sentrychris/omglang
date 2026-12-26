# omg.sh DIR LOG PART PASSES: bench.sh on OMG OS in the same QEMU. C: processors, T: seconds at most
W=${T:-300} T=$((${T:-300}+20)) bash $(dirname $0)/typed.sh $1/omg.img $2 "/usr/bin/bash /bench.sh $3 $4" "bench done" -cpu max -smp ${C:-2} -m 1024M
grep -a "^\[TERM\]" $2 | sed 's/^\[TERM\] //' | tr -d '\r' | sed -n '/bench.sh/,$p' | tail -n +2
