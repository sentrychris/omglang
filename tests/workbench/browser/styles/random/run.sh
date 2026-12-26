# bash run.sh SEED N [LINES]: random sheets in both browsers
cd /tmp/w/sty/r; d=/tmp/w/sty/r/s$1; mkdir -p $d
sed "s#/tmp/w/sty/r/rg.json#$d/rg.json#g; s#/tmp/w/sty/r/rgo.html#$d/rgo.html#" rgen.py > $d/rgen.py; python3 $d/rgen.py $1 $2
sed "s#/tmp/w/sty/r/rg.json#$d/rg.json#; s#/tmp/w/sty/pg#$d/pg#g" rcmp2.py > $d/c.py
(cd /tmp/w/idl; NODE_PATH=$(npm root -g) node tool/con.js $d/rgo.html 300 > $d/pg.a 2>&1) &
/tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 $d/rgo.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > $d/pg.b; wait
python3 $d/c.py ${3:-10} | cut -c1-420
