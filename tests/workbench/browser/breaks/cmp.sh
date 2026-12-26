# cmp.sh PAGE...: a page of the repository in both, with the fonts of the repository; how long ours takes
cd /tmp/w/psl; for n; do (cd /tmp/w/idl; NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/psl/tests/browser/pages/js/$n.html 4000 > /tmp/w/brk/$n.chr 2>&1) &
s=$(date +%s%N); OMG_FONTS=tools/draw/fonts /tmp/w/svg/browser --console --dump --wait 20000 tests/browser/pages/js/$n.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/brk/$n.our; e=$(date +%s%N); wait
echo "$n: $(( (e-s)/1000000 )) ms, $(wc -l < /tmp/w/brk/$n.chr) lines"; diff -a /tmp/w/brk/$n.chr /tmp/w/brk/$n.our | head -${L:-12} | cut -c1-200; done
