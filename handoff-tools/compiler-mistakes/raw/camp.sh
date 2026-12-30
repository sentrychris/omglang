#!/bin/bash
# camp.sh FROM TO [arm] [c]: random raw-mode programs, x64 and also ARM or C
T=$(readlink -f /tmp/tc3)/omg; R=/home/user/omglang/tests/raw; W=/tmp/w/raw/r$1; mkdir -p $W; cd $W
for s in $(seq $1 $2); do
 rm -f p.x p.a p.c.out random random.arm random.c.out
 $T $R/check/random.omg $s 60 plain > plain.omg; { cat $R/lib.omg; $T $R/check/random.omg $s 60 raw; } > random.omg
 timeout 20 $T plain.omg > plain.out 2>&1 || { echo "seed $s: plain exit $?"; continue; }
 $T --build --raw random.omg random 2>&1 | grep -v '^built'; timeout 20 ./random 2>&1 | cmp -s - plain.out || echo "seed $s x64 differs"
 case "$*" in *arm*) $T --build --raw --target linux-arm64 random.omg random.arm 2>&1 | grep -v '^built'; timeout 60 qemu-aarch64 random.arm 2>&1 | cmp -s - plain.out || echo "seed $s arm differs";; esac
 case "$*" in *" c"*) $T --build --raw --target c random.omg random.c.out 2>&1 | grep -v '^built'; timeout 20 ./random.c.out 2>&1 | cmp -s - plain.out || echo "seed $s c differs";; esac
done; echo "seeds $1 to $2 done"
