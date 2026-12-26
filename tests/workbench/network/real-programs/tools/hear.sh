# hear.sh CARD: uhear on a machine with this card, and peer_hear at the other end of its cable
W=/tmp/os/tcpc; D=/tmp/os/pkt/h_$1; mkdir -p $D; cd $W
$D/../peer_hear > $D/out 2>&1 & P=$!
for i in $(seq 100); do grep -q "^port" $D/out && break; sleep 0.1; done
port=$(sed -n 's/^port //p' $D/out | tr -d '\r')
case $1 in usb*) dev="-device qemu-xhci -device usb-net,netdev=n0";; *) dev="-device $1,netdev=n0";; esac
bash /tmp/os/typed.sh /tmp/os/pkt/hear.img 30 -netdev socket,id=n0,connect=127.0.0.1:$port $dev -- uhear > $D/log 2>&1
wait $P; echo "== $1"; grep -v "^port" $D/out; grep -a "FAULT\|PANIC\|TERM\] hear" $D/log
