f=$1; T=${2:-/tmp/tc8}; n=/tmp/w/co/h_$(basename $f .omg)
$T/omg --vm $f > $n.vm 2>&1; $T/omg $f > $n.x64 2>&1; $T/omg --emit-js $f $n.js; node $n.js > $n.jso 2>&1; $T/omg --emit-c $f $n.c; gcc -O0 -w -I$T $n.c -o $n.bin -lm -ldl && $n.bin > $n.co 2>&1
for w in x64 jso co; do echo "== vm against $w"; diff $n.vm $n.$w; done
