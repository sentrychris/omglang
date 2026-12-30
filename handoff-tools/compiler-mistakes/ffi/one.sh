#!/bin/bash
# one.sh SEED [TOOLCHAIN]: gen.py's program as machine code and through C
s=$1; tc=${2:-/tmp/tc14}; d=/tmp/w/ffi/r/$s; mkdir -p $d; cd $d
python3 ../../gen.py $s . || exit 1
gcc -O1 -w -shared -fPIC lib.c -o lib.so || { echo "$s: gcc"; exit 1; }
timeout 20 $tc/omg p.omg ./lib.so > jit.txt 2>&1; cmp -s jit.txt want.txt || { echo "$s: machine code differs"; bad=1; }
if [ -n "$C" ]; then
$tc/omg --build p.omg pc --target c > c.log 2>&1 && timeout 20 ./pc ./lib.so > c.txt 2>&1; cmp -s c.txt want.txt || { echo "$s: C differs"; bad=1; }; fi
[ -z "$bad" ] && rm -rf $d
exit 0
