# ab.sh NAME: a page of tests/browser/pages/js in the build before and the one now
f=$1; cd /tmp/w/psl; o=/tmp/w/sty/ab; mkdir -p $o
for b in /tmp/w/sty/browser-head /tmp/w/svg/browser; do timeout 30 $b --console --dump --size 1292x762 --wait 3000 tests/browser/pages/js/$f.html > $o/$f.$(basename $b) 2>&1; done
cmp -s $o/$f.browser-head $o/$f.browser || { echo "== $f"; diff $o/$f.browser-head $o/$f.browser | cut -c1-260 | head -${N:-10}; }
