#!/bin/bash
# go.sh SEEDS...: three at a time
cd /tmp/w/sopdiff; n=0
for i in "$@"; do python3 stories.py $i ${N:-40} > s$i.txt; ./run.sh s$i.txt ./browser $((18300+10*n)) > o$i.txt 2>&1 & n=$((n+1)); done; wait
for i in "$@"; do tail -n1 o$i.txt; done
