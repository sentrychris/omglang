# all scripts of tests/browser/js in the engine $1
cd /tmp/wa/tests/browser/js; for f in *.js; do [ -f want/${f%.js}.txt ] || continue; TZ=UTC timeout 60 $1 $2 $f > /tmp/w/je/o.txt 2>&1; cmp -s /tmp/w/je/o.txt want/${f%.js}.txt || { echo "BAD $f"; diff /tmp/w/je/o.txt want/${f%.js}.txt | head -${3:-6}; }; done; echo suite done
