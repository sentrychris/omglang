# there.sh NS: the other side, in a network of its own: OpenVPN twice, WireGuard, a web server and iperf3
. /tmp/os/tun/vpn/env.sh; N=$1; ip netns list | grep -q "^$N\b" || ip netns add $N; R=/tmp/os/tun/vpn/r/$N; mkdir -p $R/www; cd $R
[ -f $R/pids ] && kill $(cat $R/pids) 2>/dev/null; sleep 0.3; : > $R/pids
[ -f www/big ] || { head -c 3000000 $D/x/usr/sbin/openvpn > www/big; echo hello > www/index.html; }
at() { ip netns exec $N "$@"; }; bg() { ip netns exec $N "$@" > $R/$LOG.log 2>&1 < /dev/null & echo $! >> $R/pids; }
at ip link set lo up; at ip addr add 10.99.0.1/32 dev lo 2>/dev/null
export LD_LIBRARY_PATH=$L PATH=$X:$PATH
O="--ca $K/ca.crt --cert $K/server.crt --key $K/server.key --dh none --topology subnet --keepalive 1 6 --verb 3 --data-ciphers AES-256-GCM:CHACHA20-POLY1305 --persist-tun"
LOG=udp bg openvpn --port 1194 --proto udp --dev vt --dev-type tun --server 10.77.0.0 255.255.255.0 --push "route 10.99.0.0 255.255.255.0" $O
LOG=tcp bg openvpn --port 1195 --proto tcp-server --dev va --dev-type tap --server 10.76.0.0 255.255.255.0 --push "redirect-gateway def1" $O
LOG=wg bg wireguard-go -f w$N
sleep 1; at wg set w$N listen-port 51820 private-key $K/a.wg peer $(cat $K/b.pub) preshared-key $K/psk allowed-ips 10.78.0.2/32
at ip addr add 10.78.0.1/24 dev w$N; at ip link set w$N mtu 1420 up
I=/tmp/os/real/t/usr/lib/x86_64-linux-gnu; LOG=web bg python3 -I -m http.server 8098 --bind 0.0.0.0 -d $R/www; LOG=iperf; LD_LIBRARY_PATH=$I bg /tmp/os/real/t/usr/bin/iperf3 -s
sleep 0.5; at ip -o addr | tr -s ' ' | cut -d' ' -f2-4; for p in $(cat pids); do kill -0 $p || echo "$p is gone"; done
