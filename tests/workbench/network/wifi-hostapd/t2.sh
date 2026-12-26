# t2.sh TAG PORT SECONDS "hostapd lines" "commands in the access point (after a line 'up')" "commands here, in the namespace" [password]
T=$1 P=$2 S=$3 X="$4" H="$6" PW="${7-a secret for the test}" NS=w$1; cd /tmp/os/wifi
THEN="$5" bash bench/ap.sh $P $S ap$T "$X" > /dev/null 2>&1 &
ip netns del $NS 2>/dev/null; ip netns add $NS; ip netns exec $NS ip link set lo up
timeout $((S-4)) ./join $P omgnet "$PW" wlan0 $NS > run/join$T.log 2>&1 &
for i in $(seq $((S-8))); do grep -q " up$\| down: " run/join$T.log && break; sleep 1; done
echo "=== $T"
B=/tmp/os/wifi/rd/bin/busybox
if grep -q " up$" run/join$T.log; then ip netns exec $NS ip addr add 192.168.77.9/24 dev wlan0; export B T; ip netns exec $NS bash -c "$H" 2>&1; fi
wait; cut -c1-160 run/join$T.log | tail -n +3 | head -${LINES_MAX:-14}; grep -a "www/big" run/ap$T.log | cut -c1-32
