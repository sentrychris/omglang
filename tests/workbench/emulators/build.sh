#!/bin/bash
# build.sh OUT [omgfile] : through C for x86-64
set -e
cd /home/user/omglang; bin/omg --emit-c ${2:-tests/gb/run_rom.omg} /tmp/w/$1.c; cd /tmp/w; gcc -O3 -march=x86-64-v2 -g1 -o $1 $1.c -lm
