#!/bin/bash
# run.sh SEED T CHECKED [c]
T=$2; C=$3; d=/tmp/w/cs/d$1; rm -rf $d; mkdir -p $d; cd $d; cp ../zoo.omg .; python3 ../gen.py $1 > p.omg
$C/omg p.omg > x 2>xe; q=$?; [ $q = 0 ] && tail -1 x | grep -q ' 0 wrong' || echo "$1 x64 exit $q $(grep -m1 WRONG x | cut -c1-250) $(grep -v '^ ' xe | tail -1 | cut -c1-200)"
[ $q = 0 ] || exit 0
$T/omg --vm p.omg > v 2>&1; cmp -s x v || echo "$1 vm $(diff x v | head -3 | tr '\n' '~' | cut -c1-250)"
$T/omg --emit-js p.omg p.js 2>/dev/null && node p.js > j 2>&1; cmp -s x j || echo "$1 js $(diff x j | head -3 | tr '\n' '~' | cut -c1-250)"
if [ "$4" = c ]; then $T/omg --emit-c p.omg p.c 2>/dev/null && gcc -O0 -w -fsanitize=address,undefined -fno-sanitize=alignment -o p p.c -lm -lpthread -ldl && ./p > c 2>ce; cmp -s x c || echo "$1 c $(diff x c | head -3 | tr '\n' '~' | cut -c1-250) $(grep -m1 ERROR ce)"; fi
cp p.omg f.omg; $T/omg --fmt f.omg > fe 2>&1; cp f.omg g.omg; $T/omg --fmt g.omg >/dev/null 2>&1; cmp -s f.omg g.omg || echo "$1 fmt twice"; $T/omg f.omg > fx 2>&1; cmp -s x fx || echo "$1 fmt changes $(diff x fx | head -3 | tr '\n' '~' | cut -c1-250) $(head -2 fe)"
$T/omg --check p.omg 2>&1 | grep -v '^ ' | cut -c1-200 >> ../checks
tail -1 x >> ../sum; [ -z "$KEEP" ] && [ $q = 0 ] && cmp -s x v && cmp -s x j && rm -rf $d; true
