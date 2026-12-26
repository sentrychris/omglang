# sta.sh PORT SECONDS NAME SCRIPT [adapter options]: a real Linux with its own driver for the imitated adapter.
# SCRIPT runs in it once wlan0 is there (or is not after 10 s).
P=$1 S=$2 N=$3 X=$4; shift 4; D=/tmp/os/wifi/run; mkdir -p $D
W=$(mktemp -d $D/sta.XXXX); cp -r /tmp/os/wifi/rd $W/rd
mkdir -p $W/rd/lib/firmware; cp /tmp/os/wifi/bench/mt7601u.bin $W/rd/lib/firmware/
cp /tmp/os/wifi/chip /tmp/os/wifi/omg-tap /tmp/os/wifi/omg-usb-talk $W/rd/bin/; { cat <<'X'
insmod /k/xhci-pci-renesas.ko 2>/dev/null; insmod /k/xhci-pci.ko; :
for i in $(seq 100); do ip link show lo >/dev/null 2>&1 && break; sleep 0.1; done
X
cat "$X"; } > $W/rd/t/run.sh
(cd $W/rd && find . | cpio -o -H newc 2>/dev/null | gzip -1 > ../rd.gz); rm -rf $W/rd
timeout $((S+30)) qemu-system-x86_64 -M q35 -m 384M -display none -no-reboot -kernel /tmp/os/linux/x/boot/vmlinuz-* -initrd $W/rd.gz -append "console=ttyS0 quiet loglevel=7 panic=-1" \
  -serial file:$D/$N.log -nic none -device qemu-xhci -chardev socket,id=c,path=$W/s,server=on,wait=off -device usb-redir,chardev=c > $W/qemu.out 2>&1 &
q=$!
for i in $(seq 50); do [ -S $W/s ] && break; sleep 0.1; done
timeout $((S+30)) /tmp/os/wifi/adapter/usb_wifi $W/s $P "$@" > $D/$N.air 2>&1 &
a=$!
( sleep $S; kill $q 2>/dev/null ) & z=$!
( [ -n "$PULL" ] && for i in $(seq $((10*S))); do grep -aq "^PULL" $D/$N.log && { kill $a; break; }; sleep 0.1; done ) &
wait $q; sleep 0.3; kill $a $z 2>/dev/null; cat $W/qemu.out; rm -rf $W
