# stop.sh: what there.sh has started
for n in vl vo; do f=/tmp/os/tun/vpn/r/$n/pids; [ -f $f ] && kill $(cat $f) 2>/dev/null; done; true
