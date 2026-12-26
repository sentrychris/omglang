#!/bin/bash
# pa - r1 - r2 - pb : 10.1.0.0/24, 10.2.0.0/24 (mtu 1400), 10.3.0.0/24 ; fd01:: fd02:: fd03::
for n in pa r1 r2 pb; do ip netns del $n 2>/dev/null; ip netns add $n; ip netns exec $n ip link set lo up; ip netns exec $n sh -c 'echo "0 2147483647" > /proc/sys/net/ipv4/ping_group_range; echo 1 > /proc/sys/net/ipv4/ip_forward; echo 1 > /proc/sys/net/ipv6/conf/all/forwarding; echo 0 > /proc/sys/net/ipv4/icmp_ratelimit; echo 0 > /proc/sys/net/ipv6/icmp/ratelimit; echo 0 > /proc/sys/net/ipv6/conf/default/accept_dad; echo 0 > /proc/sys/net/ipv6/conf/all/accept_dad'; done
link() { # ns1 if1 a1 ns2 if2 a2 net mtu
  ip link add $2 netns $1 type veth peer name $5 netns $4
  ip -n $1 addr add 10.$7.0.$3/24 dev $2; ip -n $4 addr add 10.$7.0.$6/24 dev $5
  ip -n $1 addr add fd0$7::$3/64 dev $2 nodad; ip -n $4 addr add fd0$7::$6/64 dev $5 nodad
  ip -n $1 link set $2 mtu $8 up; ip -n $4 link set $5 mtu $8 up
}
link pa e0 1 r1 e0 2 1 1500; link r1 e1 1 r2 e0 2 2 1400; link r2 e1 1 pb e0 2 3 1500
ip -n pa route add default via 10.1.0.2; ip -n pa -6 route add default via fd01::2
ip -n r1 route add 10.3.0.0/24 via 10.2.0.2; ip -n r1 -6 route add fd03::/64 via fd02::2
ip -n r2 route add 10.1.0.0/24 via 10.2.0.1; ip -n r2 -6 route add fd01::/64 via fd02::1
ip -n pb route add default via 10.3.0.1; ip -n pb -6 route add default via fd03::1
