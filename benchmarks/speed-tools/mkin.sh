#!/bin/bash
# mkin.sh DIR BIN: build the toolchain of the tree in DIR, starting with BIN, until its bytes repeat
case "$1" in /tmp/?*) ;; *) echo "$1 would be emptied first, so it must lie in /tmp"; exit 2;; esac; cd $1 || exit 1; rm -rf bin; cp -r $2 bin
scripts/build.sh > /tmp/w/build.$$.log 2>&1 || { tail -5 /tmp/w/build.$$.log; exit 1; }
for i in 1 2 3; do cp bin/omg /tmp/w/first.$$; scripts/build.sh > /tmp/w/build.$$.log 2>&1 || { tail -5 /tmp/w/build.$$.log; exit 1; }; cmp bin/omg /tmp/w/first.$$ && { echo "$1: same bytes after $i"; ls -l bin/omg | awk '{print $5}'; exit 0; }; done
