cd /tmp/w/shd/r; [ -s o/$1.html ] || node gen.js $1 > o/$1.html
for k in "" --collect-always; do timeout 100 /tmp/w/svg/browser --console --dump $k --size 1292x762 --wait 20000 o/$1.html > n/$1c$k.txt 2>&1; done
cmp -s n/$1c.txt n/$1c--collect-always.txt && echo "$1 same $(wc -l < n/$1c.txt)" || echo "$1 DIFF"
