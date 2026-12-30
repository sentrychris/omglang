#!/bin/bash
# many.sh SEED TOOLCHAIN: two programs in one file, and one line by line in the interactive mode
s=$1; T=$2; d=/tmp/w/nmd/m$s; rm -rf $d; mkdir -p $d/a $d/b; cd $d
python3 /tmp/w/kt/named.py $s $d/a 25; python3 /tmp/w/kt/named.py $((s+5000)) $d/b 25
printf 'one a/p.omg\ntwo b/p.omg\n' > list
$T/omg --build --many list out > log 2>&1 || { echo "$s many: $(tail -2 log | cut -c1-200)"; exit; }
for x in one:a two:b; do ln -sf out ${x%:*}; ./${x%:*} > o 2>&1; cmp -s o ${x#*:}/exp || echo "$s many ${x%:*} differs: $(diff o ${x#*:}/exp | head -3 | cut -c1-200)"; done
cd a; HOME=$d timeout 60 $T/omg < p.omg > ../r 2>&1; cd ..
sed 's/^\(\(>>>\|\.\.\.\) \?\)*//' r | grep -v "^$\|^OMG 0\|^Type a line of a" > r1; grep -v '^$' a/exp > e1; cmp -s r1 e1 || echo "$s repl differs: $(diff r1 e1 | head -6 | cut -c1-200)"
rm -rf $d
