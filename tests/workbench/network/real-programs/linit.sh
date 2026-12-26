export PATH=/usr/bin:/bin:/usr/sbin
B=/busybox
$B mount -t proc p /proc; $B mount -t sysfs s /sys; $B mount -t devtmpfs d /dev 2>/dev/null; $B mkdir -p /dev/shm /dev/pts; $B mount -t devpts d /dev/pts; $B mount -t tmpfs t /dev/shm; $B ln -sf /proc/self/fd /dev/fd
$B ip link set lo up; $B mount -o remount,rw /
/usr/bin/bash /bench.sh "$PART" "$PASSES" < /dev/null
$B sync; $B poweroff -f
