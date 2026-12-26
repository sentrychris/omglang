# pg.sh FILE [LINES]: a page of /tmp/w/sty in Chromium and in ours (console), the differences
cd /tmp/w/idl; (NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/sty/$1 300 > /tmp/w/sty/pg.a) & 
/tmp/w/svg/browser --console --dump --size 1292x762 --wait 20000 /tmp/w/sty/$1 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/sty/pg.b; wait
diff /tmp/w/sty/pg.a /tmp/w/sty/pg.b | cut -c1-${3:-400} | head -${2:-60}; wc -l < /tmp/w/sty/pg.a
