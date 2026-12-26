#!/bin/bash
# build named commands
cd /tmp/w/unix
for n in "$@"; do rm -f /tmp/ub/$n; done
for n in "$@"; do ( /tmp/prev7/bin/omg --check tools/unix/$n.omg; /tmp/prev7/bin/omg --build tools/unix/$n.omg /tmp/ub/$n >/dev/null ) & done; wait
