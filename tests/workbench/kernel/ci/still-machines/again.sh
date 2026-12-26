#!/bin/bash
# again.sh SNAP NAME SECONDS: start the frozen machine again and again; print how each went
D=/tmp/fl/r-$2; rm -rf $D; mkdir -p $D; mkfifo $D/mon
cp $1/os.img $1/stick.qcow2 $D/
end=$((SECONDS + $3)); n=0; bad=0
while [ $SECONDS -lt $end ]; do
    n=$((n + 1)); : > $D/log
    ${QEMU:-qemu-system-x86_64} -m 256M -display none -vga std -drive "format=qcow2,file=$D/os.img" -device qemu-xhci,id=usb -drive "if=none,id=stick,format=qcow2,file=$D/stick.qcow2" -device usb-storage,drive=stick,bus=usb.0 -device intel-hda -device hda-output,audiodev=snd0 -audiodev wav,id=snd0,path=$D/heard.wav,out.frequency=48000 -serial file:$D/log -monitor stdio -loadvm here < $D/mon > $D/qemu.out 2>&1 &
    P=$!; exec 9> $D/mon
    for ((i = 0; i < 1000; i++)); do grep -q "test: playing$\|test: playing.$\|BADEND" $D/log && break; kill -0 $P 2>/dev/null || break; sleep 0.1; done
    if grep -q BAD $D/log || ! grep -q "test: playing" $D/log; then bad=$((bad + 1)); cp $D/log /tmp/fl/bad-$2-$n.log; cp $D/qemu.out /tmp/fl/bad-$2-$n.out; fi
    exec 9>&-; kill -9 $P 2>/dev/null; wait $P 2>/dev/null
    echo "$n $(tr -d '\r' < $D/log | grep -o ' at [0-9.]*$' | tr '\n' ' ')"
done
echo "$2: $n times, $bad bad"; rm -rf $D
