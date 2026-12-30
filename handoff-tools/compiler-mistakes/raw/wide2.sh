#!/bin/bash
# wide.sh FROM TO [arm] [c]
T=$(readlink -f ${TC:-/tmp/tc3})/omg; R=/home/user/omglang/tests/raw; W=/tmp/w/raw/w$1${TAG:-}; mkdir -p $W; cd $W
for s in $(seq $1 $2); do
 rm -f p.x p.a p.c.out random random.arm random.c.out
 python3 /tmp/w/raw/wide.py $s 40 $RING > g.omg 2> want || { echo "seed $s generator"; continue; }; cat $R/lib.omg g.omg > p.omg
 $T --build --raw p.omg p.x 2>&1 | grep -v '^built'; timeout 20 ./p.x > got 2>&1; cmp -s got want || { echo "seed $s x64 differs: $(diff got want | head -3 | tr '\n' ' ')"; cp p.omg ../bad$s.omg; cp want ../bad$s.want; }
 case "$*" in *arm*) $T --build --raw --target linux-arm64 p.omg p.a 2>&1 | grep -v '^built'; timeout 60 qemu-aarch64 p.a > got 2>&1; cmp -s got want || { echo "seed $s arm differs: $(diff got want | head -3 | tr '\n' ' ')"; cp p.omg ../bad$s.omg; cp want ../bad$s.want; };; esac
 case "$*" in *" c"*) $T --build --raw --target c p.omg p.c.out 2>&1 | grep -v '^built'; timeout 20 ./p.c.out > got 2>&1; cmp -s got want || { echo "seed $s c differs: $(diff got want | head -3 | tr '\n' ' ')"; cp p.omg ../bad$s.omg; cp want ../bad$s.want; };; esac
done; echo "seeds $1 to $2 done"
