#!/bin/bash
# ways.sh PROG.omg ARGS...: run it every way at once, outputs /tmp/w/b/NAME.{x64,vm,c,js}; WAYS="x64 vm c js"
# VMARGS: other arguments for the interpreter, which is slow (its output is compared as a prefix)
O=${OMG:-/tmp/w/omg/bin/omg}; p=$1; shift; n=$(basename $p .omg); B=/tmp/w/b
one() {
  w=$1; shift
  case $w in
    x64) $O --build $p $B/$n >/dev/null || exit 1; c="$B/$n";;
    vm) c="$O --vm $p"; [ -n "$VMARGS" ] && set -- $VMARGS;;
    c) CFLAGS=${CFLAGS:--O1} $O --build $p $B/$n.cc --target c >/dev/null 2>&1; c="$B/$n.cc";;
    js) $O --emit-js $p $B/$n.js >/dev/null; c="node $B/$n.js";;
  esac
  s=$(date +%s%N); timeout ${T:-100} $c "$@" > $B/$n.$w.out 2>&1
  echo "$w: exit $? $(( ($(date +%s%N)-s)/1000000 )) ms"
}
for w in ${WAYS:-x64 vm c js}; do one $w "$@" & done; wait
for w in ${WAYS:-x64 vm c js}; do [ $w = x64 ] && continue
  z=$(stat -c %s $B/$n.$w.out); if [ $w = vm ] && [ -n "$VMARGS" ]; then cmp <(head -c $((z-1)) $B/$n.x64.out) <(head -c $((z-1)) $B/$n.vm.out); else cmp $B/$n.x64.out $B/$n.$w.out; fi; done
