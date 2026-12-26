# pg.sh NAME [LINES] [WIDTH]: a page of this folder in Chromium and in ours (console), the differences
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/shd/$1.html 300 > /tmp/w/shd/$1.a 2>&1) &
timeout 40 /tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/shd/$1.html 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/shd/$1.b; wait
diff -a /tmp/w/shd/$1.a /tmp/w/shd/$1.b | cut -c1-${3:-300} | head -${2:-60}; wc -l < /tmp/w/shd/$1.a
