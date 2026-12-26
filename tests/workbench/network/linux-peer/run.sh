#!/bin/bash
# run.sh <img> <MB> <loss> <dup> <late> <seed>   (inside unshare -n)
mkdir -p /tmp/os/lx/$RUN; cd /tmp/os/lx/$RUN; rm -f ready; python3 ../relay.py $3 $4 $5 $6 & 
while [ ! -e ready ]; do sleep 0.1; done
dnsmasq -d -C /dev/null -i tap0 --bind-dynamic --dhcp-range=10.9.0.50,10.9.0.60,1h --dhcp-leasefile=$PWD/leases -R --address=/test.lan/10.9.0.1 >dns.log 2>&1 & D=$!
: > os.log
qemu-system-x86_64 -m 128M -display none -drive format=raw,file=$1,snapshot=on -serial file:os.log -fw_cfg "name=opt/omgos/cmdline,string=console=serial net=echo" -netdev socket,id=n,connect=127.0.0.1:5555 -device ${7:-e1000},netdev=n & Q=$!
for i in $(seq 100); do IP=$(grep -a -o "DHCPACK(tap0) [0-9.]*" dns.log | tail -1 | cut -d' ' -f2); [ -n "$IP" ] && break; sleep 0.3; done
sleep 4; echo "address: $IP"; [ -n "$IP" ] && timeout ${T:-100} python3 ../peer.py $IP $2; echo "peer exit $?"
grep -a "FAIL\|PANIC\|fault" os.log | head; kill $Q $D; wait
