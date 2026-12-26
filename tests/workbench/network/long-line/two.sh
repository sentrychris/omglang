# two.sh TAG DELAY MBIT QUEUE LOSS SEED: the kernel before and the new one side by side
cd /tmp/os/wan; t=$1; shift
unshare -n bash wan.sh b_$t omg /tmp/os/wan/${B:-im_stampbase.img} "$@" > res_b_$t 2>&1 &
unshare -n bash wan.sh n_$t omg /tmp/os/wan/im_tcpc.img "$@" > res_n_$t 2>&1 &
wait; grep -h "KB/s\|relay\|PANIC" res_b_$t; echo; grep -h "KB/s\|relay\|PANIC" res_n_$t; echo
