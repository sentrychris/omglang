# net and ip say how the network is, and net changes the settings in /etc/network. What
# they say was written by hand: net is our own, and the ip of other systems does not
# read files. The folder r plays the part of a machine.

mkdir -p r/etc r/proc/net
net() { command net --root r "$@" 2>&1; echo "[$?]"; }
ip() { command ip -root r "$@" 2>&1; echo "[$?]"; }
file() { cat r/etc/network; echo "--"; }
cat > r/proc/net/dev << 'END'
Inter-|   Receive                                                |  Transmit
 face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
    lo:    1234      12    0    0    0     0          0         0     1234      12    0    0    0     0       0          0
  eth0:12345678901    5678    1    2    0     0          0         0   987654    4321    0    3    0     0       0          0
END
cat > r/proc/net/arp << 'END'
IP address       HW type     Flags       HW address            Mask     Device
10.0.2.2         0x1         0x2         52:55:0a:00:02:02     *        eth0
10.0.2.9         0x1         0x0         00:00:00:00:00:00     *        eth0
END
cat > r/proc/net/if_inet6 << 'END'
00000000000000000000000000000001 01 80 10 80       lo
fec0000000000000505400fffe123456 02 40 40 00     eth0
fe80000000000000505400fffe123456 02 40 20 80     eth0
END
cat > r/proc/net/ipv6_route << 'END'
fec00000000000000000000000000000 40 00000000000000000000000000000000 00 00000000000000000000000000000000 00000100 00000001 00000000 00480001     eth0
fe800000000000000000000000000000 40 00000000000000000000000000000000 00 00000000000000000000000000000000 00000100 00000001 00000000 00000001     eth0
00000000000000000000000000000000 00 00000000000000000000000000000000 00 fe800000000000000000000000000002 00000400 00000001 00000000 00450003     eth0
00000000000000000000000000000000 00 00000000000000000000000000000000 00 00000000000000000000000000000000 ffffffff 00000001 00000000 00200200       lo
ff000000000000000000000000000000 08 00000000000000000000000000000000 00 00000000000000000000000000000000 00000100 00000001 00000000 00000001     eth0
END
cat > r/proc/net/route << 'END'
Iface	Destination	Gateway 	Flags	RefCnt	Use	Metric	Mask		MTU	Window	IRTT
eth0	00000000	0202000A	0003	0	0	0	00000000	0	0	0
eth0	0002000A	00000000	0001	0	0	0	00FFFFFF	0	0	0
END
cat > r/proc/net/status << 'END'
card Intel 82540EM
mac 52:54:00:12:34:56
link up
from dhcp
state ok
address 10.0.2.15/24
gateway 10.0.2.2
dns 10.0.2.3
lease 86012
address6 fec0::5054:ff:fe12:3456/64
address6 fe80::5054:ff:fe12:3456/64
gateway6 fe80::2
dns6 fec0::3
END
printf '1\tlo        :     1      V3\n\t\t\t\t010000E0     1 0:00000000\t\t0\n2\teth0      :     2      V3\n\t\t\t\tFB0000E0     2 0:00000000\t\t0\n\t\t\t\t010000E0     1 0:00000000\t\t0\n' > r/proc/net/igmp
printf '2    eth0            2     0     3333000000fb\n2    eth0            1     0     01005e000001\n' > r/proc/net/dev_mcast
printf '2    eth0            ff0200000000000000000000000000fb     2 00000004 0\n' > r/proc/net/igmp6

echo "-- ip"
for what in address link route neighbour maddress; do echo "\$ ip $what"; ip $what; done
for what in "a" "-6 r" "-4 a show eth0" "a s dev lo" "-br a" "-br l" "-o a" "-s l show eth0" "-f inet6 n" "ro" "-4 maddr"; do echo "\$ ip $what"; ip $what; done
for to in 1.1.1.1 10.0.2.99 10.0.2.15 2001:db8::1 fe80::9 ::1; do echo "\$ ip route get $to"; ip route get $to | sed 's/uid [0-9]*/uid N/'; done
for bad in "addr add 1.2.3.4/24 dev eth0" "foo" "a show eth9" "route get nowhere" "route get"; do echo "\$ ip $bad"; ip $bad; done

echo "-- net"
net
net 192.168.1.20/24 192.168.1.1 9.9.9.9; file
echo "the rest stays when one thing changes"
net 2001:db8::20/64 fe80::1
net dns 2001:db8::53
net ipv6 off; file
net dhcp
net ipv6 on; file
net dns none; file
echo "mistakes change nothing"
for bad in "192.168.1.20" "192.168.1.20/24 192.168.2.1" "192.168.1.255/24" "192.168.1.20/24 192.168.1.1 nowhere" "nonsense" \
    "dns 300.1.1.1" "dns" "ipv6 perhaps" "fe80::1/64" "::1/64" "127.0.0.1/8" "224.0.0.1/24" "1.2.3.4/33" "1.2.3.4/24 1.2.3.4" "2001:db8::1" \
    "1.2.3.4/24 1.2.3.1 1.1.1.1 2.2.2.2"; do
    echo "\$ net $bad"; net $bad
done
file
echo "a file that makes no sense"
echo "address 1.2.3.4" > r/etc/network
net dns 9.9.9.9; file; cat r/etc/network.old
echo "how it is, in words"
sed 's/^state ok/state asking/; /^address /d; /^gateway /d; /^dns /d; /^lease/d' r/proc/net/status > r/new; mv r/proc/net/status r/all; mv r/new r/proc/net/status
net
sed 's/^from dhcp/from file/; /^lease/d; /6 /d' r/all > r/proc/net/status
echo "rival 02:00:00:00:00:01" >> r/proc/net/status
net
sed 's/^link up/link down/; s/^state ok/state none/; /^address/d; /^gateway/d; /^dns/d; /^lease/d; /6 /d' r/all > r/proc/net/status
echo "ipv6 off" >> r/proc/net/status
echo "error line 3" >> r/proc/net/status
net
echo "card none" > r/proc/net/status
net
: > r/proc/net/status
net
