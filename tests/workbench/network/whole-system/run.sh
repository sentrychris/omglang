# run.sh TAG [qemu options]: starts the machine, monitor in $S/mon, access point's stdin in $S/do
S=/tmp/os/wifi/sys; cd $S; tag=$1; shift
rm -f mon do *.sock; mkfifo mon do
port=$((12000 + RANDOM % 7000)); echo $port > port
qemu-system-x86_64 -m 256M -display none -vga std -snapshot -drive "format=raw,file=$S/os.img" -serial file:$S/$tag.log -monitor stdio -nic none -device qemu-xhci,id=usb \
  -chardev socket,id=c1,server=on,wait=off,path=$S/1.sock -device usb-redir,chardev=c1,id=adapter,bus=usb.0 "$@" < mon > $S/$tag.qemu 2>&1 &
echo $! > qemu.pid
exec 8> mon
for i in $(seq 100); do [ -S 1.sock ] && break; sleep 0.1; done
./usb_wifi 1.sock $port quiet > $tag.usb 2>&1 &
echo $! > usb.pid
./point $port Home wpa2/wpa3 "a good password" 6 < do > $tag.point 2>&1 &
echo $! > point.pid
exec 7> do
sleep ${LIFE:-600}
echo quit >&8
