#!/bin/bash
# th.sh NAME BUILD...: build in the tree host, and compare the script NAME
cd /tmp/os/host; O=/tmp/os/ping/bin/omg; n=$1; shift
for f in "$@"; do $O --check $f.omg; $O --build $f.omg /tmp/os/ping/ours/$(basename $f) | grep -v ^built; done
export TREE=/tmp/os/host; for w in real ours; do bash /tmp/os/ping/rec.sh $w $n & done; wait; diff /tmp/os/ping/$n.real /tmp/os/ping/$n.ours && echo same; head -c 600 /tmp/os/ping/$n.ours.err
