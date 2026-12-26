# prof.sh IMG LOG "typed line" "start line" SECONDS [qemu opts]: where the processors are, some 25 times a second
img=$1; log=$2; line=$3; start=$4; secs=$5; shift 5; : > $log; fifo=$log.fifo; [ -p $fifo ] || mkfifo $fifo
timeout $((secs+90)) nice -n 5 qemu-system-x86_64 -display none -vga std -serial file:$log -monitor stdio -drive format=raw,file=$img -snapshot -fw_cfg name=opt/omgos/cmdline,string=console=serial "$@" < $fifo > $log.mon 2>&1 &
exec 3> $fifo
for i in $(seq 600); do grep -q "Desktop ready" $log && break; sleep 0.1; done
type() { local s=$1 i c; for ((i=0;i<${#s};i++)); do c=${s:i:1}; case $c in " ") c=spc;; /) c=slash;; -) c=minus;; .) c=dot;; esac; echo "sendkey $c 20" >&3; sleep 0.06; done; echo "sendkey ret 20" >&3; }
type "$line"; for i in $(seq 900); do grep -aq "$start" $log && break; sleep 0.1; done
for ((i=0;i<secs*25;i++)); do echo "info registers -a" >&3; sleep 0.037; done
echo quit >&3; exec 3>&-; wait
python3 $(dirname $0)/prof.py $img $log.mon
