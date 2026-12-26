# suite.sh NAME...: suites in a copy of the stack, at the same time
c=/tmp/w/jcopy-s; rm -rf $c; mkdir -p $c; cd /tmp/w/stack; tar --exclude=.git -cf - . | tar -C $c -xf -; cd $c; git init -q .
for n in "$@"; do ( timeout 280 bash tests/$n.sh > /tmp/w/jt/s-$n.txt 2>&1; echo "ended $?" >> /tmp/w/jt/s-$n.txt ) & done; wait
for n in "$@"; do echo "$n: $(grep -c ✓ /tmp/w/jt/s-$n.txt) right, $(grep -c ✗ /tmp/w/jt/s-$n.txt) wrong, $(tail -1 /tmp/w/jt/s-$n.txt)"; grep -A6 ✗ /tmp/w/jt/s-$n.txt | head -12 | cut -c1-200; done
