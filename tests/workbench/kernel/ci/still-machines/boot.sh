#!/bin/bash
# boot.sh DISK NAME [SECONDS]: start it, let Ada in, wait for "test: rounds", print what the script says
D=/tmp/fl/m-$2; rm -rf $D; mkdir -p $D; cp --sparse=always "$1.img" $D/os.img; mkfifo $D/mon
${QEMU:-qemu-system-x86_64} -m 256M -display none -vga std -drive format=raw,file=$D/os.img -device intel-hda -device hda-output,audiodev=snd0 -audiodev wav,id=snd0,path=$D/heard.wav,out.frequency=48000 -serial file:$D/log -monitor stdio < $D/mon > $D/qemu.out 2>&1 &
P=$!; exec 9> $D/mon
until_said() { for ((i = 0; i < 3000; i++)); do grep -q "test: $1" $D/log 2>/dev/null && return; kill -0 $P 2>/dev/null || return; sleep 0.1; done; }
until_said login
for k in a d a tab tab e n g i n e tab e n g i n e ret; do echo "sendkey $k 20" >&9; sleep 0.05; done
for ((n = 0; n < ${3:-240}; n++)); do grep -q "test: rounds" $D/log && break; kill -0 $P 2>/dev/null || break; sleep 1; done
grep "test:" $D/log | tr -d '\r' > /tmp/fl/said-$2.txt
echo quit >&9; exec 9>&-; sleep 1; kill -0 $P 2>/dev/null && kill -9 $P; rm -rf $D/os.img
