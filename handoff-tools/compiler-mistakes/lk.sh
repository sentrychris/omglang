#!/bin/bash
# lk.sh FILE...: which programs leak through C (LeakSanitizer)
T=${TC:-/tmp/tc2}
one() { f=$1; n=$(basename $f .omg); $T/omg --emit-c $f lk/$n.c >/dev/null 2>&1 && gcc -O0 -g1 -w -fsanitize=address -I $T lk/$n.c -o lk/$n -lm -ldl 2>/dev/null && (cd $(dirname $f); ASAN_OPTIONS=detect_leaks=1 timeout 60 /tmp/w/lk/$n < /dev/null > /tmp/w/lk/$n.out 2> /tmp/w/lk/$n.err); echo "$n $(grep SUMMARY lk/$n.err)"; rm -f lk/$n lk/$n.c; }
export -f one; export T
printf '%s\n' "$@" | xargs -P2 -I{} bash -c 'one {}'
