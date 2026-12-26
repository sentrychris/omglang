# lin.sh DIR LOG PART PASSES [kernel words]: bench.sh on Ubuntu's kernel. C: processors, T: seconds at most
here=$(cd $(dirname $0); pwd); d=$1; log=$2; part=$3; passes=$4; shift 4
timeout ${T:-300} qemu-system-x86_64 -cpu max -smp ${C:-2} -m 1024M -display none -monitor none -serial file:$log -drive format=raw,file=$d/lin.img -snapshot -no-reboot \
  -kernel $here/vmlinuz -append "root=/dev/sda ro console=ttyS0 quiet init=/usr/bin/bash PART=$part PASSES=$passes $* -- /linit.sh" < /dev/null
grep -a "^[a-z0-9 ]*[: ].*" $log | tr -d '\r'
