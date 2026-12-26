# two.sh: machines one and two on one cable with QEMU's router. Lines "1 cmd" and "2 cmd" are typed there; "sleep N" waits.
D=/tmp/os/nmd; CB=$((13000 + RANDOM % 5000)); declare -A Q
for h in one two; do rm -f $D/$h.mon $D/$h.log; mkfifo $D/$h.mon; done
S="-m 256M -display none -snapshot -monitor stdio"
qemu-system-x86_64 $S -drive format=raw,file=$D/one.img -serial file:$D/one.log -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
  -netdev user,id=n0 -netdev hubport,hubid=1,id=h0,netdev=n0 -netdev socket,id=n1,listen=127.0.0.1:$CB -netdev hubport,hubid=1,id=h1,netdev=n1 \
  -netdev hubport,hubid=1,id=h2 -device e1000e,netdev=h2,mac=52:54:00:00:00:01 ${PCAP:+-object filter-dump,id=f1,netdev=h2,file=$D/one.pcap} < $D/one.mon > $D/one.qemu 2>&1 & A=$!
exec 7> $D/one.mon; sleep 0.5
qemu-system-x86_64 $S -drive format=raw,file=$D/two.img -serial file:$D/two.log -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
  -netdev socket,id=n0,connect=127.0.0.1:$CB -device ${CARD2:-virtio-net-pci},netdev=n0,mac=52:54:00:00:00:02 < $D/two.mon > $D/two.qemu 2>&1 & B=$!
exec 8> $D/two.mon
for h in one two; do for i in $(seq 300); do grep -q "NET\] address 10" $D/$h.log 2>/dev/null && grep -q "Desktop ready" $D/$h.log && break; sleep 0.1; done; done
key() { local c="$2"; case "$c" in " ") c=spc;; .) c=dot;; /) c=slash;; -) c=minus;; _) c=shift-minus;; :) c=shift-semicolon;; "&") c=shift-7;; ">") c=shift-dot;; [A-Z]) c=shift-${c,,};; esac; echo "sendkey $c 20" >&$1; sleep 0.04; }
for l in "$@"; do case "$l" in sleep*) $l;; *) f=$((6 + ${l%% *})); t=${l#* }; for ((i=0;i<${#t};i++)); do key $f "${t:i:1}"; done; echo "sendkey ret" >&$f; sleep ${S1:-0.7};; esac; done
sleep 1; kill -9 $A $B; exec 7>&- 8>&-; for h in one two; do echo "=== $h"; tr -d '\r' < $D/$h.log | grep -a "\[NET\]\|\[TERM\]\|FAULT\|PANIC"; done; grep -v "sendkey\|^QEMU\|^$" $D/one.qemu | head -3
