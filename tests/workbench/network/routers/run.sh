#!/bin/bash
# run.sh: OMG OS behind r1 of lab.sh, asks machines over the two routers
cd /tmp/os/probe; at=/tmp/os/ping/lab; O=/tmp/os/ping/bin/omg
ip netns exec r1 ip tuntap add t0 mode tap 2>/dev/null; ip -n r1 addr add 10.4.0.1/24 dev t0 2>/dev/null; ip -n r1 link set t0 up
ip -n r2 route replace 10.4.0.0/24 via 10.2.0.1
if [ "$1" != again ]; then
$O tools/os/build_system.omg --omg $O --list tests/os-unix/system.toml --size 128 --add tests/os-unix/inside.sh=check/inside.sh --add tests/os-unix/check.toml=etc/services/check.toml --add $at/lab.sh=check/scripts/lab.sh $at/os > $at/build 2>&1 || { tail -5 $at/build; exit 1; }
fi
(ip netns exec pb timeout 60 nc -u -l -W 1 5000 > $at/udp.got < /tmp/os/ping/lab/answer) & (seq 1 3 | ip netns exec pb timeout 60 nc -l 5001 > $at/tcp.got) &
ip netns exec r1 timeout 80 qemu-system-x86_64 -m 256M -display none -monitor none -no-reboot -serial file:$at/log -drive format=raw,file=$at/os.img -netdev tap,id=n,ifname=t0,script=no,downscript=no -device ${CARD:-e1000},netdev=n < /dev/null
$O tools/os/image.omg get $at/os.img check/said/lab $at/said > /dev/null; cat $at/said; echo ---; cat $at/udp.got; wc $at/tcp.got
