#!/bin/bash
# run.sh GEN FROM TO REF WAYS...: programs of GEN every way against REF; ways: x64 vm mem js c arm old (the toolchain before)
G=$1; A=$2; B=$3; REF=$4; shift 4; T=$(readlink -f ${TC:-/tmp/tc7}); K=$(readlink -f ${CK:-/tmp/checked7}); O=$(readlink -f /tmp/tc4)
D=/tmp/w/s2/d_$(basename $G .py)_$A; mkdir -p $D
lim() { ( ulimit -v 4000000; exec "$@" ); }
way() { local w=$1 f=$2 o=$3
 case $w in x64) lim timeout 20 $T/omg $f;; old) lim timeout 20 $O/omg $f;; vm) lim timeout 40 $T/omg --vm $f;; mem) (ulimit -v 6000000; exec timeout 60 $K/omg $f);;
 steps) $T/omg --build --steps $f $o.st >/dev/null && lim timeout 40 $o.st;; dbg) $T/omg --build --debug $f $o.st >/dev/null && lim timeout 40 $o.st;; many) (cd $(dirname $f); echo "pr $(basename $f)" > $o.ls; $T/omg --build --many $o.ls $o.st > /dev/null && lim timeout 20 $o.st pr);;
 js) $T/omg --emit-js $f $o.js >/dev/null && timeout 20 node $o.js;;
 c) $T/omg --emit-c $f $o.c >/dev/null && gcc -O1 -w -o $o.x $o.c -lm -ldl && timeout 60 $o.x;;
 arm) $T/omg --build $f $o.arm --target linux-arm64 >/dev/null && timeout 100 qemu-aarch64 $o.arm;; esac; }
n=0; bad=0
for s in $(seq $A $B); do f=$D/s$s.omg; python3 $G $s > $f; way $REF $f $D/s$s > $D/ref 2>$D/ref.err; rc=$?; n=$((n+1))
 for w in "$@"; do way $w $f $D/s$s > $D/$w.out 2>$D/$w.err; r2=$?
  grep -q 'out of memory\|MemoryError' $D/ref.err $D/$w.err && { oom=$((oom+1)); continue; }
  if [ $rc != $r2 ] || ! cmp -s $D/ref $D/$w.out; then bad=$((bad+1)); echo "DIFF $w $f exit $rc $r2: $(diff $D/ref $D/$w.out | head -3 | cut -c1-150 | tr '\n' ' ') $(tail -1 $D/$w.err | cut -c1-120)"; cp $f $D/keep_$s.omg; fi; done
 rm -f $D/s$s*; done
echo "$n programs, $bad differences, ${oom:-0} out of memory"; [ $rc = 0 ] || tail -2 $D/ref.err
