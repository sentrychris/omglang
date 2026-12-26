#!/bin/bash
# mkarm.sh NAME : NAME.arm from NAME.c
cd /tmp/w; clang -w -O3 --target=aarch64-linux-gnu -mcpu=cortex-a53 -static -g1 -o $1.arm $1.c -lm $CF
