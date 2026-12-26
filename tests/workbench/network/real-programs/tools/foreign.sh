# foreign.sh CARD PORT
cd /tmp/os/real; python3 /tmp/os/pkt/foreign.py $2 & p=$!
D="-device $1,netdev=n"; [ "$1" = usb-net ] && D="-device qemu-xhci -device usb-net,netdev=n"
[ "$1" = linux ] && { sed 's/-snapshot/-snapshot -netdev socket,id=n,connect=127.0.0.1:'$2' -device e1000,netdev=n/' lin.sh > /tmp/os/pkt/lin_f.sh; T=50 bash /tmp/os/pkt/lin_f.sh lf.log foreign > f_linux; kill $p; exit; }
X="-netdev socket,id=n,connect=127.0.0.1:$2 $D" IMG=sniff C=1 T=45 bash omg.sh /tmp/os/real/of_$1.log foreign > f_$1; kill $p
