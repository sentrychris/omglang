#!/bin/bash
# swp.sh NAME 'sed-expr' FILTER: builds gbt from a changed core and runs the filter
cd /tmp/w; mkdir -p v/$1; sed "$2" /home/user/omglang/tools/gb/core.omg | sed 's#import "#import "/home/user/omglang/tools/gb/#' > v/$1/core.omg
sed "s#/home/user/omglang/tools/gb/core.omg#/tmp/w/v/$1/core.omg#" gb/gbt.omg > v/$1/gbt.omg
[ -n "$X" ] && ln -sf /home/user/omglang/tools/gb/*.omg v/$1/ 2>/dev/null
/tmp/w/tcr/bin/omg --emit-c v/$1/gbt.omg v/$1/gbt.c && clang -w -O1 -o v/$1/gbt v/$1/gbt.c -lm && echo "$1: $(GBT_OUT=/tmp/w/v/$1 python3 -I py/gbt.py v/$1/gbt "$3" | tail -1)"
