# lin.sh LOG PART,PART
timeout ${T:-100} qemu-system-x86_64 -cpu max -smp 2 -m 1024M -display none -monitor none -serial file:$1 -drive format=raw,file=/tmp/os/real/lin.img -snapshot -no-reboot -kernel /tmp/os/srv/vmlinuz -append "root=/dev/sda ro console=ttyS0 quiet init=/usr/bin/bash PART=$2 -- /linit.sh" < /dev/null; tr -d '\r' < $1 | grep -a "^real" 
