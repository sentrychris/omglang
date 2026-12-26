cd /tmp/fl/clock
for n in 1 2 3; do
  ( OMG_OS_STOPS=$1 bash /tmp/w/webpmain/tests/os/qemu-stops.sh -m 128M -display none -vga std -serial file:/tmp/fl/clock/s$1-$n.log -snapshot -drive format=raw,file=disk.img > /dev/null 2>&1 & echo $! > pid$n; for i in $(seq 1 75); do sleep 1; grep -q "bin.init has ended" s$1-$n.log 2>/dev/null && break; done; kill $(cat pid$n) ) &
done; wait; grep -h "RESULT as\|ended" s$1-*.log
