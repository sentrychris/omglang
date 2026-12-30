#!/bin/bash
# nb.sh DIR REV BIN: the tree of REV in DIR, built from BIN
case "$1" in /tmp/?*) ;; *) echo "$1 would be emptied first, so it must lie in /tmp"; exit 2;; esac; rm -rf $1; mkdir -p $1; cd /home/user/omglang; git archive $2 | tar -xf - -C $1; /tmp/w/mkin.sh $1 $3
