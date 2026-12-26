# same1.sh IMG LOG "program words" LAST [qemu options]: types a line into the terminal, waits for the line LAST
img=$1; log=$2; line=$3; last=$4; shift 4
: > $log; fifo=$log.fifo; [ -p $fifo ] || mkfifo $fifo
nice -n 10 timeout ${T:-120} ${QB:-qemu-system-x86_64} -m 128M -display none -vga std -serial file:$log -monitor stdio -drive format=raw,file=$img -snapshot -fw_cfg name=opt/omgos/cmdline,string=console=serial "$@" < $fifo > /dev/null 2>$log.err &
exec 3> $fifo
for i in $(seq 600); do grep -q "Desktop ready" $log && break; sleep 0.1; done
type() { local s=$1 i c; for ((i=0;i<${#s};i++)); do c=${s:i:1}; case $c in " ") c=spc;; /) c=slash;; -) c=minus;; .) c=dot;; esac; echo "sendkey $c 20" >&3; sleep 0.06; done; echo "sendkey ret 20" >&3; }
for ((k=1;k<=${N:-1};k++)); do type "$line"; for i in $(seq $((${W:-60}*10))); do [ "$(grep -c "^\[TERM\] $last\$" $log)" -ge $k ] && break; sleep 0.1; done; done
echo quit >&3; exec 3>&-; wait
