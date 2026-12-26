# addr.sh WORKTREE : peer_addr alone
W=$1; cd $W; export OMG_OS_REQUIRE_QEMU=1
python3 /tmp/os/pkt/some.py $W osn_address 'peer_addr e1000' > /dev/null
sed -i 's/^for osn_p in umsg.*; do/for osn_p in ufire; do/; s/ --add "$OSN_W\/u\(sys\|icmp\|rights\|packets\|net\|route\|long\|group\|calls\|leave\|shut\|script\|ready\|caps\|opts\|effects\|urgent\|diag\|counts\|settings\|raw\|frames\|card\|hear\|msg\)=bin\/[a-z]*"//g; s/^for osn_peer_name in.*; do/for osn_peer_name in peer_addr peer_fire; do/' tests/some_os_net.sh
timeout 200 bash tests/some_os_net.sh > /tmp/os/pkt/addr_$(basename $W).out 2>&1; echo "== $W"; grep "✗" -A3 /tmp/os/pkt/addr_$(basename $W).out | head -12
