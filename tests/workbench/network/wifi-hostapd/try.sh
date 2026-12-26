# try.sh TAG PORT SECONDS KIND NS: hostapd in its machine, our station here, its card in the namespace NS
T=$1 P=$2 S=$3 K=$4 NS=$5; cd /tmp/os/wifi
ONLYAP=1 bash bench/pair.sh $T $P $S $K &
ip netns del $NS 2>/dev/null; ip netns add $NS; ip netns exec $NS ip link set lo up
PW="a secret for the test"; [ $K = open ] && PW=""
timeout $((S-4)) ./join $P omgnet "$PW" wlan0 $NS > run/join$T.log 2>&1 &
for i in $(seq $((S-8))); do grep -q " up$" run/join$T.log && break; sleep 1; done
ip netns exec $NS timeout 10 /tmp/os/wifi/rd/bin/busybox udhcpc -i wlan0 -n -q -t 8 -T 1 -s /tmp/os/wifi/bench/udhcpc.sh 2>&1 | tail -2
ip netns exec $NS /tmp/os/wifi/rd/bin/busybox ping -c 4 -i 0.2 -W 2 192.168.77.1 | tail -3
ip netns exec $NS curl -s -m 25 -o run/big$T -w "%{speed_download} bytes/s\n" http://192.168.77.1/big; md5sum run/big$T | cut -c1-32
grep -a "www/big" run/ap$T.log | cut -c1-32
cat run/join$T.log; wait
