#!/bin/bash
# arm.sh SEED: gen.py's program as machine code for ARM, under qemu
s=$1; tc=/tmp/tc14; d=/tmp/w/ffi/ra/$s; mkdir -p $d; cd $d
python3 ../../gen.py $s . || exit 1
aarch64-linux-gnu-gcc -O1 -w -shared -fPIC lib.c -o liba.so
$tc/omg --build p.omg pa --target linux-arm64 > b.log 2>&1
timeout 40 qemu-aarch64 -s 67108864 -L /usr/aarch64-linux-gnu ./pa ./liba.so > a.txt 2>&1; cmp -s a.txt want.txt || { echo "$s: ARM differs"; bad=1; }
[ -z "$bad" ] && rm -rf $d
exit 0
