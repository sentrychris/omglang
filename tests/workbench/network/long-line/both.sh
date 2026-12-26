# both.sh TAG DELAY MBIT QUEUE LOSS SEED: Linux and OMG OS beside each other, ways.omg
cd /tmp/os/wan; t=$1; shift
[ -n "$NOL" ] || NIC=virtio-net-pci unshare -n bash wan.sh l_$t linux /tmp/os/wan/${L:-lrw}.gz "$@" > res_l_$t 2>&1 &
unshare -n bash wan.sh o_$t omg /tmp/os/wan/${I:-im_bbr}.img "$@" > res_o_$t 2>&1 &
wait; grep -h "KB/s\|relay\|PANIC\|rate" res_l_$t | cut -c1-140; echo; grep -h "KB/s\|relay\|PANIC\|rate" res_o_$t| cut -c1-140; echo
