# wan.sh TAG omg|linux IMG DELAY MBIT QUEUE LOSS SEED [IMG for omg]: inside unshare -n
T=$1 K=$2 IMG=$3; shift 3; D=/tmp/os/wan/$T; mkdir -p $D; cd $D; rm -f ready; python3 ../relay3.py "$@" > relay.txt 2>&1 & R=$!
cd $D; while [ ! -e ready ]; do sleep 0.1; done
python3 ../server.py > server.txt 2>&1 & S=$!
if [ $K = omg ]; then
dnsmasq -d -C /dev/null -i tap0 --bind-dynamic --dhcp-range=10.9.0.50,10.9.0.60,1h --dhcp-leasefile=$PWD/leases -R >dns.log 2>&1 & DN=$!
rm -f mon; mkfifo mon; : > log
qemu-system-x86_64 -m 256M -display none -vga std -snapshot -drive format=raw,file=$IMG -fw_cfg "name=opt/omgos/cmdline,string=console=serial" -serial file:log -monitor stdio -netdev socket,id=n,connect=127.0.0.1:5555 -device virtio-net-pci,netdev=n < mon > q.out 2>&1 & Q=$!
exec 8> mon
for t in $(seq 400); do grep -aq "Desktop ready" log && break; sleep 0.1; done; sleep 5
for k in u r a t e ret; do echo "sendkey $k" >&8; sleep 0.05; done
else
qemu-system-x86_64 -m 256M -display none -no-reboot -kernel /tmp/os/linux/x/boot/vmlinuz-* -initrd $IMG -append "console=ttyS0 quiet loglevel=3 panic=-1" -serial file:log -netdev socket,id=n,connect=127.0.0.1:5555 -device ${NIC:-e1000},netdev=n > q.out 2>&1 & Q=$!
fi
for t in $(seq ${SECS:-70}); do grep -aq "rate done" log && break; sleep 1; done
kill $Q $DN $S; sleep 0.3; kill $R; tr -d '\r' < log | grep -a "rate [a-z]\|PANIC" | sed "s/^\[TERM\] //; s/^/$T: /"; cat relay.txt
