# alone.sh WORKTREE : only the machine without a network card
W=$1; cd $W; export OMG_OS_REQUIRE_QEMU=1 OMG_NATIVE=/tmp/os/term/bin/omg
python3 /tmp/os/pkt/some.py $W osn_alone '' > /dev/null
python3 - tests/some_os_net.sh <<'P'
import re,sys
s=open(sys.argv[1]).read()
keep='ucounts usettings uraw ustamps uports uways uframes ucard utun uchange uscope uwild'
s=re.sub(r'^for osn_p in umsg.*; do','for osn_p in %s; do'%keep,s,flags=re.M)
s=re.sub(r' --add "\$OSN_W/(u(?!sock)[a-z0-9]*)=bin/\1"',lambda m:m.group(0) if m.group(1) in keep.split() else '',s)
s=re.sub(r'^for osn_peer_name in.*; do','for osn_peer_name in ; do',s,flags=re.M)
open(sys.argv[1],'w').write(s)
P
cp tests/some_os_net.sh /tmp/os/pkt/some_alone.sh
time timeout 300 bash tests/some_os_net.sh > /tmp/os/pkt/alone_$(basename $W).out 2>&1; echo "== $W"; grep "✗" -A3 /tmp/os/pkt/alone_$(basename $W).out | cut -c1-400 | head -40; tail -2 /tmp/os/pkt/alone_$(basename $W).out
unlink tests/some_os_net.sh
