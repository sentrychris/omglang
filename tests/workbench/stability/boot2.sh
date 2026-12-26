#!/bin/bash
IMG=$1; WAITFOR=${2:-stability-done}; MAXS=${3:-540}
L=/tmp/w/dk/sys.log; M=/tmp/w/dk/sysmon; rm -f "$L" "$M"; mkfifo "$M"
qemu-system-x86_64 -m 256M -display none -vga std -drive format=raw,file=$IMG \
  -serial file:$L -monitor stdio <"$M" >/tmp/w/dk/sysqemu.out 2>&1 &
Q=$!; exec 8>"$M"
keys(){ for k in "$@"; do echo "sendkey $k 20" >&8; sleep 0.05; done; }
for t in $(seq 900); do grep -q "test: login" "$L" 2>/dev/null && break; kill -0 $Q 2>/dev/null || break; sleep 0.1; done
echo ">> login at $(date +%T)"; sleep 0.5
keys a d a tab tab e n g i n e tab e n g i n e ret
end=$((SECONDS+MAXS))
while [ $SECONDS -lt $end ]; do grep -q "test: $WAITFOR" "$L" 2>/dev/null && break; kill -0 $Q 2>/dev/null || break; sleep 0.3; done
echo ">> '$WAITFOR' seen=$(grep -c "test: $WAITFOR" "$L") at $(date +%T)"
# wait for clean poweroff (QEMU exits)
for t in $(seq 150); do kill -0 $Q 2>/dev/null || break; sleep 0.2; done
if kill -0 $Q 2>/dev/null; then echo ">> did NOT power off, killing"; kill -9 $Q 2>/dev/null; fi
wait $Q 2>/dev/null; exec 8>&-
echo "===== live ST markers ====="; tr -d '\r' < "$L" | grep -aE 'ST n=|test:' | tail -40
