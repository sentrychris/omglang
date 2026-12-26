# addr2.sh WORKTREE : peer_addr, peer_fire and peer_hear alone
W=$1; cd $W; export OMG_OS_REQUIRE_QEMU=1 OMG_NATIVE=/tmp/os/term/bin/omg
python3 /tmp/os/pkt/some.py $W osn_address 'peer_addr e1000' > /dev/null
python3 - tests/some_os_net.sh <<'P'
import re,sys
s=open(sys.argv[1]).read()
s=re.sub(r'^for osn_p in umsg.*; do','for osn_p in ufire uhear; do',s,flags=re.M)
s=re.sub(r' --add "\$OSN_W/(u(?!fire|hear|sock)[a-z0-9]*)=bin/\1"','',s)
s=re.sub(r'^for osn_peer_name in.*; do','for osn_peer_name in peer_addr peer_fire peer_hear; do',s,flags=re.M)
open(sys.argv[1],'w').write(s)
P
timeout 200 bash tests/some_os_net.sh > /tmp/os/pkt/addr_$(basename $W).out 2>&1; echo "== $W"; grep "✗" -A3 /tmp/os/pkt/addr_$(basename $W).out | head -20; tail -2 /tmp/os/pkt/addr_$(basename $W).out
mv tests/some_os_net.sh /tmp/os/pkt/some_last.sh
