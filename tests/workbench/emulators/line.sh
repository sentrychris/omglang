#!/bin/bash
# line.sh BIN GAME FN_START_LINE FN_END_LINE : instructions by C line in cpu_run
R=/tmp/roms/hbgba/$2.gba
valgrind --tool=callgrind --dump-line=yes --callgrind-out-file=/tmp/w/ln.$2.a $1 $R 200 --play --raw >/dev/null 2>&1 &
valgrind --tool=callgrind --dump-line=yes --callgrind-out-file=/tmp/w/ln.$2.b $1 $R 230 --play --raw >/dev/null 2>&1 &
wait
