# pj.sh NAME [LINES] [MS]: a page of tests/browser/pages/js in Chromium and in ours
P=/tmp/w/psl/tests/browser/pages/js/$1.html; cd /tmp/w/ft
(NODE_PATH=$(npm root -g) node /tmp/w/idl/tool/con.js $P ${3:-2500} 2>/dev/null | grep -v "^Failed to\|^OTS\|^Access to\|^Slow" > pj-$1.a) &
OMG_FONTS=/tmp/w/psl/tools/draw/fonts timeout 40 /tmp/w/svg/browser --console --dump --wait 20000 $P 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > pj-$1.b; wait
diff -a pj-$1.a pj-$1.b | cut -c1-300 | head -${2:-60}; echo "$(wc -l < pj-$1.a) lines, $(diff -a pj-$1.a pj-$1.b | grep -c '^<') differ"
