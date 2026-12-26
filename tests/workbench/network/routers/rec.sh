#!/bin/bash
# rec.sh real|ours NAME: what a script says, in a network of its own
cd "$(mktemp -d /tmp/os/ping/try.XXXX)"; [ $1 = real ] && P=/tmp/os/ping/real/sys:/usr/bin:/bin || P=/tmp/os/ping/ours:/usr/bin:/bin
unshare -n sh -c "ip link set lo up; echo '0 2147483647' > /proc/sys/net/ipv4/ping_group_range; env -i PATH=$P HOME=$PWD LC_ALL=C.UTF-8 timeout 40 bash --norc ${TREE:-/tmp/os/probe}/tests/unix/$2.sh" > /tmp/os/ping/$2.$1 2> /tmp/os/ping/$2.$1.err
