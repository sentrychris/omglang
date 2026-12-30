#!/bin/bash
s=$1; T=$2; d=/tmp/w/nmd/r$s; rm -rf $d; mkdir -p $d; cd $d; python3 /tmp/w/kt/named.py $s $d; $T/omg --build p.omg p --target linux-arm64 >/dev/null 2>&1; timeout 60 qemu-aarch64 -s 67108864 ./p > a 2>a.err; cmp -s a exp && rm -rf $d || echo "$s arm differs: $(diff a exp | head -4 | cut -c1-200)"
