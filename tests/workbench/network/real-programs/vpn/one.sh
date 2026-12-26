# one.sh l|o PART: a part on one of the two systems alone
cd /tmp/os/tun/vpn/r; [ $1 = l ] && { T=${T:-60} ip netns exec vl bash /tmp/os/real/lin.sh $PWD/$2.l.log $2; exit; }
IMG=${IMG:-vpn} T=${T:-60} ip netns exec vo bash /tmp/os/real/omg.sh $PWD/$2.o.log $2
