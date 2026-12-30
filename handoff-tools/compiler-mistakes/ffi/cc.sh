#!/bin/bash
# cc.sh SEED: gen.py's program through C (tc15), and with CCA=1 for ARM under qemu
s=$1; tc=/tmp/tc15; d=/tmp/w/ffi/rc/$s; mkdir -p $d; cd $d
python3 ../../gen.py $s . || exit 1
$tc/omg --emit-c p.omg p.c >/dev/null || exit 1
gcc -O1 -w -shared -fPIC lib.c -o lib.so; gcc ${O:--O1} -w p.c -o pc -lm -ldl 2> c.log
timeout 20 ./pc ./lib.so > c.txt 2>&1; cmp -s c.txt want.txt || { echo "$s: C differs"; bad=1; }
if [ -n "$CCA" ]; then
aarch64-linux-gnu-gcc -O1 -w -shared -fPIC lib.c -o liba.so; aarch64-linux-gnu-gcc -O1 -w p.c -o pa -lm -ldl 2> a.log
timeout 40 qemu-aarch64 -L /usr/aarch64-linux-gnu ./pa ./liba.so > a.txt 2>&1; cmp -s a.txt want.txt || { echo "$s: C on ARM differs"; bad=1; }; fi
[ -z "$bad" ] && rm -rf $d
exit 0
