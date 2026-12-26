# osrun.sh TAG PORT SECONDS KIND [adapter options] [-- qemu options]
T=$1 P=$2 S=$3 K=$4; shift 4; cd /tmp/os/wifi; A=(); while [ $# -gt 0 ] && [ "$1" != -- ]; do A+=("$1"); shift; done; shift
[ -n "$NOAP" ] || ONLYAP=1 bash bench/pair.sh $T $P $S $K &
W=$(mktemp -d run/os.XXXX)
( for i in $(seq 100); do [ -S $W/s ] && break; sleep 0.1; done; exec timeout $S ./adapter/usb_wifi $W/s $P quiet "${A[@]}" > run/os$T.air 2>&1 ) &
ENDS="script ended" PRE=${PRE:-2} T=6000 bash /tmp/os/typed.sh /tmp/os/wifi/osimg.img $((S-12)) -nic none -device qemu-xhci,id=usb -chardev socket,id=c,path=$W/s,server=on,wait=off -device usb-redir,chardev=c,bus=usb.0 "$@" -- "${LINE:-busybox sh /t.sh}" > run/os$T.txt 2>&1
grep "^log" run/os$T.txt | sed 's/log //' | xargs -I{} cp {} run/os$T.log
wait; rm -rf $W; tail -3 run/os$T.air
