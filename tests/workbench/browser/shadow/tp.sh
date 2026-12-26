# tp.sh NAME [HASH] [LINES]: a page of tests/browser/pages/js in both, the differences
f=/tmp/w/psl/tests/browser/pages/js/$1.html; o=/tmp/w/shd/tp-$1${2//[#]/_}
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js $f$2 ${W:-4000} > $o.a 2>&1) &
timeout 60 /tmp/w/svg/browser --console --dump --size 1292x762 --wait 50000 "$f$2" 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > $o.b; wait
diff -a $o.a $o.b | cut -c1-260 | head -${3:-20}; wc -l < $o.a
