# pg.sh FILE.html [LINES]: Chromium against ours
cd /tmp/w/ft; b=${1%.html}; (node /tmp/w/idl/tool/con.js /tmp/w/ft/$b.html ${3:-800} 2>/dev/null | grep -v "^Failed to\|^OTS\|^Access to\|^Slow" > $b.a) &
OMG_FONTS=/tmp/w/psl/tools/draw/fonts timeout 40 /tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/ft/$b.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > $b.b; wait
diff -a $b.a $b.b | cut -c1-300 | head -${2:-60}; echo "$(wc -l < $b.a) lines, $(diff -a $b.a $b.b | grep -c '^<') differ"
