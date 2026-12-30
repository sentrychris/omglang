#!/bin/bash
# arm.sh: the whole corpus built for ARM, in qemu; prints what differs
cd /home/user/omglang; mkdir -p /tmp/w/arm; rm -rf /tmp/w/arm/*
one() { n=$(basename $1 .omg); [ -f tests/conformance/$n.expected ] || exit 0; d=/tmp/w/arm/$n; mkdir -p $d
 bin/omg --build $1 $d/x --target linux-arm64 > $d/log 2>&1 || { echo "BUILD $n"; exit; }
 (cd tests/conformance/.. && cd .. && timeout 100 qemu-aarch64 -s 70000000 $d/x > $d/out 2>/dev/null </dev/null); cmp -s $d/out tests/conformance/$n.expected || echo "DIFF $n"; rm -f $d/x; }
export -f one
ls tests/conformance/*.omg | xargs -P 4 -I{} bash -c 'one {}'; echo done
