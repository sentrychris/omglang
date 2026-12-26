#!/bin/bash
# buildc.sh OUT [SRC]: through C with clang for x86-64. Says which plain
# variables of the GBA core have lost their type, which makes them slow.
set -e
cd /home/user/omglang; bin/omg --emit-c ${2:-tests/gb/run_rom.omg} /tmp/w/$1.c; cd /tmp/w
python3 -I /tmp/w/py/types.py $1.c
clang -w -O3 -march=x86-64-v2 -g1 -o $1 $1.c -lm
