# one.sh NAME TAG "END": alone, without a card
cd /tmp/os/real/tk; cp /tmp/os/tcpc/tests/os-net/$1.expected $1.l; ENDS="$3" PRE=2 bash omg.sh $1 $2 60 -nic none > $1.d 2>&1; echo "$1: $(head -1 $1.d) $(grep -c '^[<>]' $1.d)"
