#!/bin/bash
# ref.sh <MB> <loss> <dup> <late> <seed>  (inside unshare -n): Linux on both ends
mkdir -p /tmp/os/lx/$RUN; cd /tmp/os/lx/$RUN; rm -f ready stop; sysctl -qw net.ipv4.tcp_congestion_control=cubic; python3 ../relay2.py $2 $3 $4 $5 & 
while [ ! -e ready ]; do sleep 0.1; done
unshare -n sleep 300 & P=$!; sleep 0.5
ip link set tap1 netns $P
N="nsenter --net=/proc/$P/ns/net"
$N sh -c "ip addr add 10.9.0.50/24 dev tap1; ip link set tap1 up; sysctl -qw net.ipv4.tcp_congestion_control=cubic"
for d in tap0; do ethtool -K $d gso off tso off gro off >/dev/null 2>&1; done
$N python3 ../echo.py & E=$!
sleep 1; timeout 100 python3 ../bigreno.py 10.9.0.50 $1
touch stop; kill $E $P; ping -c1 -W1 10.9.0.50 >/dev/null 2>&1; wait
