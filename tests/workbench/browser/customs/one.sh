# one.sh SEED: one page in both, the first difference
cd /tmp/w/ce/r; node gen.js $1 > p$1.html; sed -i 's/<\/script>`/&/' p$1.html
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/ce/r/p$1.html 400 > /tmp/w/ce/r/$1.a) &
/tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/ce/r/p$1.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/ce/r/$1.b; wait
cd /tmp/w/ce/r; if cmp -s $1.a $1.b; then echo "$1 same $(wc -c < $1.a)"; else echo "$1 DIFF $(diff -a $1.a $1.b | sed -n 2p | cut -c1-300)"; fi
