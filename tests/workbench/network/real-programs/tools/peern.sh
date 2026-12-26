# peern.sh NAME CARD CMDLINE [ARG]: another peer, whole
W=${W:-/tmp/os/tcpc}; N=$1; CARD=$2; D=/tmp/os/tk/peer/$1$4; mkdir -p $D; cd $W; export OMG_NATIVE=/tmp/os/term/bin/omg
$OMG_NATIVE --build tests/os-net/$N.omg $D/peer > $D/b 2>&1 || cat $D/b
$OMG_NATIVE tools/os/build_os.omg $D/os > $D/k 2>&1 || tail -5 $D/k
timeout ${SECS:-100} $D/peer $4 > $D/out 2>&1 & P=$!
for i in $(seq 100); do grep -q "^port" $D/out && break; sleep 0.1; done
port=$(sed -n 's/^port //p' $D/out | tr -d '\r')
qemu-system-x86_64 -m 128M -display none -snapshot -drive format=raw,file=$D/os.img -serial file:$D/log -fw_cfg "name=opt/omgos/cmdline,string=$3" -netdev socket,id=n0,connect=127.0.0.1:$port -device $CARD,netdev=n0 > $D/q 2>&1 & Q=$!
wait $P; kill $Q; grep -v "^ok" $D/out; echo "$N: $(grep -c ^ok $D/out) ok"; grep -a "FAULT\|PANIC\|BUG:" $D/log
