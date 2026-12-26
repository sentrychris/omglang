#!/bin/bash
# fz.sh CMD FIRSTSEED N SHOW : four seeds at once
cd /tmp/uf
for i in 0 1 2 3; do (timeout 110 python3 fuzz.py $1 $(($2+i)) $3 ${4:-3} >/tmp/fz.$1.$i 2>&1) & done; wait
grep -h ^$1 /tmp/fz.$1.?; cat /tmp/fz.$1.? | grep -v "^$1 cases" | cut -c1-${5:-700} | head -${6:-60}
