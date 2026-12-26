#!/bin/bash
# buildn.sh OUT [SRC]: as buildc.sh, with the preview compiler
set -e
cd /home/user/omglang; /tmp/w/tcr/bin/omg --emit-c ${2:-tests/gb/run_rom.omg} /tmp/w/$1.c; cd /tmp/w
clang -w -O3 -march=x86-64-v2 -g1 -o $1 $1.c -lm
