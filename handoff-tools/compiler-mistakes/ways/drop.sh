f=$1; b=${f%.omg}; /tmp/tc8/omg --vm $f > $b.vm 2>&1; /tmp/checked8/omg --build $f $b.bin > $b.b 2>&1; timeout 20 $b.bin > $b.x 2>&1; r=$?
[ $r = 0 ] || echo "$b exit $r $(tail -2 $b.x | tr '\n' ' ' | cut -c1-160)"; [ $r != 0 ] || cmp -s $b.vm $b.x || { echo "$b differs"; diff $b.vm $b.x | head -4; }
