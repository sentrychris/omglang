# parts.sh WORKTREE: the four parts, each in a machine of its own
cd /tmp/os/ftest; python3 parts.py; MORE="/tmp/os/ftest/mounted1.sh=mounted1.sh /tmp/os/ftest/mounted2.sh=mounted2.sh /tmp/os/ftest/mounted3.sh=mounted3.sh /tmp/os/ftest/mounted4.sh=mounted4.sh /tmp/os/ftest/mounted5.sh=mounted5.sh" bash disk.sh $1 /tmp/os/ftest/p
for i in ${P:-1 2 3 4}; do W=${S:-85} T=$((${S:-85}+15)) bash /tmp/os/srv/typed.sh /tmp/os/ftest/p.img /tmp/os/ftest/p$i.log "/usr/bin/bash /in.sh $i" "folders done" -cpu max -smp ${C:-1} -m 1024M & done; wait
for i in ${P:-1 2 3 4}; do echo "== $i"; tr -d '\r' < p$i.log | grep -a "folder\|PROGRAM\|PANIC\|FAULT\|\[KILL" | sed 's/^\[TERM\] folder //' | tail -n +2; done
