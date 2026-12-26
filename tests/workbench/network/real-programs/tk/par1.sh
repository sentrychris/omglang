# par1.sh NAME...: the same without a network card
one() { cd /tmp/os/real/tk; e=/tmp/os/tcpc/tests/os-net/$1.expected; [ -f $e ] || e=/tmp/os/tcpc/tests/fixtures/os/$1.expected
 W=/tmp/os/tcpc bash one.sh $1 "$(tail -1 $e | cut -d' ' -f1)" "$(tail -1 $e | cut -c1-12)" 2>&1 | tail -1; }
export -f one
cd /tmp/os/tun; for n in "$@"; do e=/tmp/os/tcpc/tests/os-net/$n.expected; [ -f $e ] || e=/tmp/os/tcpc/tests/fixtures/os/$n.expected; cp $e /tmp/os/real/tk/$n.l; done
printf '%s\n' "$@" | xargs -P 3 -I{} timeout 100 bash -c 'one {}'
