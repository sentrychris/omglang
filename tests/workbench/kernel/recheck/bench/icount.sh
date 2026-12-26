# once.sh IMG CORES LOG
IMG=$1; C=$2; L=$3; F=$L.mon; rm -f "$L" $F; mkfifo $F
qemu-system-x86_64 -icount shift=0,sleep=off -smp $C -m 256M -display none -vga std -snapshot -drive format=raw,file=$IMG -fw_cfg "name=opt/omgos/cmdline,string=console=serial" -serial file:$L -monitor stdio <$F >/dev/null 2>&1 & Q=$!
exec 8>$F
for t in $(seq 300); do grep -q "Desktop ready" "$L" 2>/dev/null && break; sleep 0.1; done; sleep 1.5
for k in b e n c h ret; do echo "sendkey $k" >&8; sleep 0.05; done
for t in $(seq 900); do grep -q "BENCH done\|PANIC\|FAULT" "$L" && break; sleep 0.1; done; sleep 0.2
kill -9 $Q; wait $Q 2>/dev/null; exec 8>&-; rm -f $F
tr -d '\r' < "$L" | grep -aE "BENCH|PANIC|FAULT" | tr '\n' ';'
