# omg.sh LOG PART,PART
W=${T:-80} T=$((${T:-80}+15)) nice -n 0 bash /tmp/os/srv/typed.sh /tmp/os/real/${IMG:-omg}.img $1 "/usr/bin/bash /real.sh ${2//,/ }" "real done" -cpu max -smp ${C:-2} -m 1024M ${X:-}
tr -d '\r' < $1 | grep -a "^\[TERM\]" | sed 's/^\[TERM\] //' | grep -a "^real\|FAULT\|PANIC"; grep -a "PANIC\|FAULT\|\[KILL" $1 | head -5
