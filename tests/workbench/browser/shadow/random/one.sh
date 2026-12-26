# one.sh SEED [LINES]: a random page in both, where they differ
cd /tmp/w/shd/r; mkdir -p o; node gen.js $1 > o/$1.html
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/shd/r/o/$1.html 300 2>&1 | grep -v "^Found declarative\|^A second declarative\|^This element does not support attachShadow" > /tmp/w/shd/r/o/$1.a) &
timeout 40 /tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/shd/r/o/$1.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/shd/r/o/$1.b; wait
d=$(diff -a /tmp/w/shd/r/o/$1.a /tmp/w/shd/r/o/$1.b | grep -c '^[<>]'); echo "$1: $d of $(wc -l < /tmp/w/shd/r/o/$1.a)"
[ -n "$2" ] && diff -a /tmp/w/shd/r/o/$1.a /tmp/w/shd/r/o/$1.b | head -$2 | cut -c1-420
