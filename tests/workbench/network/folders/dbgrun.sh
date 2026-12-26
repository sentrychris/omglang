cd /tmp/os/ftest; bash disk.sh $1 /tmp/os/ftest/$2; W=${3:-40} T=$((${3:-40}+15)) bash /tmp/os/srv/typed.sh /tmp/os/ftest/$2.img /tmp/os/ftest/$2.log "/usr/bin/bash /dbg.sh" "folders done" -cpu max -smp ${C:-2} -m 1024M
tr -d '\r' < $2.log | grep -a "^\[TERM\]\|PROGRAM\|PANIC\|FAULT\|\[KILL" | sed 's/^\[TERM\] //'
