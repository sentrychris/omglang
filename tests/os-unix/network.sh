# ip, net and ss with what the kernel itself says. QEMU gives this machine 10.0.2.15 and,
# by IPv6, an address in fec0::/64. What they print was checked by hand.
until_it() { tries=0; until "$@" > /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
has() { ip addr | grep "$1"; }
# the last part of the address by IPv6 is made up anew each time
whole() { has 'inet 10.0.2.15/24' && has 'inet6 fec0::' && ! has tentative; }
until_it whole
# how long addresses hold, and how much has come, is different each time
same() { sed 's/[0-9][0-9]*sec/Nsec/g; s/for [0-9]* h$/for N h/; s/^\(  Received *\).*/\1.../; s/^\(  Sent *\).*/\1.../; s/fec0::[0-9a-f:]*\/64/fec0::X\/64/; s/ *$//'; }
t() { printf '%s\n' "\$ $*"; "$@" 2>&1 | same; }
t ip addr
t ip link
t ip route
t ip -6 route
t ip route get 1.2.3.4
t ip -br addr
t net
echo "-- by hand"
t net 10.0.2.77/24 10.0.2.2 10.0.2.3
until_it has 'inet 10.0.2.77/24'
t ip -4 addr show eth0
t ip -4 route
t net
echo "-- without IPv6"
t net ipv6 off
gone() { ! ip addr | grep fec0; }
until_it gone
t ip -br addr
t cat /etc/network
echo "-- and back"
t net dhcp
t net ipv6 on
until_it whole
t ip -br addr
echo "-- sockets"
nc -l 127.0.0.1 700 > got < /dev/null &
until_it sh -c 'ss -tln | grep ":700 "'
ss -tln | tr -s ' '
nc 127.0.0.1 700 < /dev/null & 
until_it sh -c 'ss -tn | grep ":700 "'
ss -tn | tr -s ' ' | sed 's/:[1-9][0-9][0-9][0-9][0-9]* /:PORT /; s/:[1-9][0-9][0-9][0-9][0-9]*$/:PORT/' | sort
kill $!; wait
echo "-- who is there"
times() { sed 's/time=[0-9.]* ms/time=N ms/; s/, time [0-9]*ms/, time Nms/; s/= [0-9.]*\/[0-9.\/]* ms/= T ms/; s/, pipe [0-9]*//; s/  [0-9][0-9]*\.[0-9][0-9][0-9] ms/  N ms/g'; }
p() { echo "\$ $*"; "$@" > said 2>&1; echo "= $?" >> said; times < said; }
p ping -c 2 -i 0.01 10.0.2.2
p ping -c 2 -i 0.01 fec0::2
p ping -c 1 ::1
p ping -6 -c 1 -s 3000 ::1
p ping -c 1 -W 1 10.0.2.99
p ping -c 1 240.0.0.1
p traceroute -n -I 10.0.2.2
p traceroute -n -I fec0::2
p traceroute -n ::1
p traceroute -n -q 1 -w 30 10.0.2.99
