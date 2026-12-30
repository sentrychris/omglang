#!/bin/bash
# named.sh SEED TOOLCHAIN CHECKED [c]
s=$1; T=$2; C=$3; d=/tmp/w/nmd/d$s; rm -rf $d; mkdir -p $d; cd $d
python3 /tmp/w/kt/named.py $s $d || { echo "$s generator"; exit; }
timeout 60 $C/omg p.omg > x 2>x.err || echo "$s x64 exit $? $(grep -v '^ ' x.err | tail -2 | cut -c1-220)"
cmp -s x exp || echo "$s x64 differs: $(diff x exp | head -4 | cut -c1-200 | tr '\n' '~')"
timeout 60 $T/omg --vm p.omg > v 2>v.err; cmp -s v exp || echo "$s vm differs: $(diff v exp | head -4 | cut -c1-200| tr '\n' '~')"
$T/omg --emit-js p.omg p.js 2>j.err && timeout 60 node p.js > j 2>j.err; cmp -s j exp || echo "$s js differs: $(diff j exp 2>&1| head -4 | cut -c1-200| tr '\n' '~')"
if [ "$4" = c ]; then $T/omg --emit-c p.omg p.c && gcc -O0 -w -fsanitize=address,undefined -fno-sanitize=alignment -o p p.c -lm -lpthread -ldl 2>c.err; ASAN_OPTIONS=detect_leaks=1 timeout 100 ./p > c 2>c.err; cmp -s c exp || echo "$s c differs: $(diff c exp | head -4 | cut -c1-200| tr '\n' '~')"; grep -m1 'ERROR\|runtime error' c.err; fi
$T/omg --check p.omg > k 2>&1 || true
cp p.omg p2.omg; $T/omg --fmt p2.omg > /dev/null 2>&1; timeout 60 $T/omg p2.omg > f 2>&1; cmp -s f x || echo "$s fmt differs"
cmp -s x exp && cmp -s v exp && cmp -s j exp && { [ "$4" != c ] || cmp -s c exp; } && rm -rf $d; true
