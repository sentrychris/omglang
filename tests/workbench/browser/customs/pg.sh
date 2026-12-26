# pg.sh FILE [LINES]: a page of /tmp/w/sty in Chromium and in ours (console), the differences
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/ce/$1 300 > /tmp/w/ce/pg.a) & 
/tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/ce/$1 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/ce/pg.b; wait
diff -a /tmp/w/ce/pg.a /tmp/w/ce/pg.b | cut -c1-${3:-400} | head -${2:-60}; wc -l < /tmp/w/ce/pg.a
