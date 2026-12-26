#!/bin/bash
# mkv.sh NAME SEDFILE: gbt with a changed core, as v/NAME/gbt
cd /tmp/w; mkdir -p v/$1; sed -f $2 /home/user/omglang/tools/gb/core.omg > v/$1/core.omg; sed "s#/home/user/omglang/tools/gb/core.omg#/tmp/w/v/$1/core.omg#" gb/gbt.omg > v/$1/gbt.omg; tcr/bin/omg --emit-c v/$1/gbt.omg v/$1/gbt.c && clang -w -O1 -o v/$1/gbt v/$1/gbt.c -lm
