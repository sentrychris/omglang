# iperf.sh IMG LOG [options]: iperf3 typed into the terminal of an image, against the other side vo
img=$1; log=/tmp/os/tun/vpn/r/$2; shift 2
W=20 T=40 ip netns exec vo bash /tmp/os/srv/typed.sh /tmp/os/real/$img.img $log "/usr/bin/iperf3 -c 10.0.2.2 -t 4 ${O:--R}" "iperf Done." -cpu max -smp 2 -m 1024M "$@"
tr -d '\r' < $log | grep "sec" | sed "s/^/$img /" | cut -c1-90
