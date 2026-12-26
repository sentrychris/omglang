# peer.sh TAG CARD "test_a() test_b()" [six]: builds the kernel of $W (/tmp/os/tcp) and runs those tests of peer_tcp
W=${W:-/tmp/os/tcp}; T=$1; CARD=$2; SEL=$3; D=/tmp/os/tk/peer/$T; mkdir -p $D; cd $W; export OMG_NATIVE=/tmp/os/term/bin/omg
rm -rf $D/src; mkdir $D/src; cp -r tests $D/src/; ln -s $W/tools $D/src/tools; ln -s $W/src $D/src/src
if [ -n "$SEL" ]; then python3 - "$D/src/tests/os-net/peer_tcp.omg" "$SEL" <<'P'
import sys,re
p,sel=sys.argv[1:]; s=open(p).read()
i=s.index('        if test_open() {\n'); j=s.index('    } else {\n        check("takes an address"')
s=s[:i]+'        if test_open() {\n'+''.join('            '+x+'\n' for x in re.findall(r'test_\w+\([^)]*\)',sel))+'        }\n'+s[j:]
open(p,'w').write(s)
P
fi
$OMG_NATIVE --build $D/src/tests/os-net/peer_tcp.omg $D/peer > $D/b 2>&1 || cat $D/b
[ -n "$NOBUILD" ] || $OMG_NATIVE tools/os/build_os.omg $D/os > $D/k 2>&1 || tail -5 $D/k
timeout ${SECS:-100} $D/peer $4 > $D/out 2>&1 & P=$!
for i in $(seq 100); do grep -q "^port" $D/out && break; sleep 0.1; done
port=$(sed -n 's/^port //p' $D/out | tr -d '\r')
qemu-system-x86_64 -m 128M -display none -snapshot -drive format=raw,file=$D/os.img -serial file:$D/log -fw_cfg "name=opt/omgos/cmdline,string=net=echo" -netdev socket,id=n0,connect=127.0.0.1:$port -device $CARD,netdev=n0 $EXTRA > $D/q 2>&1 & Q=$!
wait $P; kill $Q; grep -v "^ok" $D/out; echo "$T: $(grep -c ^ok $D/out) ok"; grep -a "FAULT\|PANIC" $D/log
