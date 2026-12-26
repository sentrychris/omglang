#!/bin/bash
# gen.sh PREFIX SEED N SIDE BITS BITS_C PICTURES: films for choosing
cd /tmp/hevc/pick/new; for ((i=1;i<=$3;i++)); do /tmp/hevc/rand/make t$1 $(($2+i)) 1 $4 $5 $6 $7 >/dev/null 2>&1 || exit 1; mv t$1/$(($2+i)).h265 $1$i.h265; done; rmdir t$1
