# env.sh: programs of the packages, which are not installed here
D=/tmp/os/tun/dl; L=$(find $D/x $D/x2 -name "*.so*" -printf '%h\n' | sort -u | tr '\n' ':'); X=$D/x/usr/sbin:$D/x/usr/bin
run() { LD_LIBRARY_PATH=$L PATH=$X:$PATH "$@"; }
V=/tmp/os/tun/vpn; K=$V/k
