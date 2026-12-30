#!/bin/bash
# big.sh WAY FILE...: programs of the repository that run without arguments, x64 against WAY (c, arm, vm, mem)
W=$1; shift; T=$(readlink -f ${TC:-/tmp/tc3}); CK=$(readlink -f ${CK:-/tmp/checked3}); cd /home/user/omglang; D=/tmp/w/big/$W; mkdir -p $D
for f in "$@"; do n=$(echo ${f%.omg} | tr '/' '_'); o=/tmp/w/big/$n
 [ -f $o.x64 ] || { $T/omg --build $f $o.bin >/dev/null 2>&1; (mkdir -p $o.d; cd /home/user/omglang; H=$(mktemp -d /tmp/w/big/hXXXXXX); HOME=$H XDG_DATA_HOME=$H TMPDIR=$H timeout 30 $o.bin > $o.x64 2>$o.err </dev/null; echo "exit $?" >> $o.x64); }
 case $W in
  c) $T/omg --emit-c $f $D/$n.c >/dev/null 2>&1 && cc -O1 -w -o $D/$n $D/$n.c -lm -ldl || { echo "$f: does not build"; continue; }; R="$D/$n";;
  arm) $T/omg --build $f $D/$n --target linux-arm64 >/dev/null 2>&1 || { echo "$f: does not build"; continue; }; R="qemu-aarch64 -L /usr/aarch64-linux-gnu $D/$n";;
  mem) $CK/omg --build $f $D/$n >/dev/null 2>&1; R="$D/$n";;
  vm) R="$T/omg --vm $f";;
 esac
 H=$(mktemp -d /tmp/w/big/hXXXXXX); HOME=$H XDG_DATA_HOME=$H TMPDIR=$H timeout ${TO:-120} $R > $D/$n.out 2>$D/$n.err </dev/null; echo "exit $?" >> $D/$n.out
 cmp -s $o.x64 $D/$n.out && echo "same $f ($(wc -l < $o.x64) lines, $(tail -1 $o.x64))" || echo "DIFFERENT $f: $(diff $o.x64 $D/$n.out | head -4 | cut -c1-150 | tr '\n' '|')"
done
