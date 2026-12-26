# run.sh <script> <files...> [-- qemu options]: run the shell script with the files in /t on a real Linux
D=$(mktemp -d /tmp/os/linux/r.XXXX); cp -r /tmp/os/linux/rd $D/rd; cp $1 $D/rd/t/run.sh; shift
while [ $# -gt 0 ] && [ "$1" != "--" ]; do cp $1 $D/rd/t/; shift; done; shift
(cd $D/rd && find . | cpio -o -H newc 2>/dev/null | gzip -1 > ../rd.gz)
timeout ${LT:-60} qemu-system-x86_64 -m 512M -display none -no-reboot -kernel /tmp/os/linux/x/boot/vmlinuz-* -initrd $D/rd.gz -append "console=ttyS0 quiet loglevel=3 panic=-1" -serial file:$D/log "$@" > $D/qemu.out 2>&1
tr -d '\r' < $D/log | sed -n '/=== start/,/=== end/p'; rm -rf $D
