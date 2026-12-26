# sv.sh NAME [LINES]: a page from the test server, in Chromium and in ours
cd /tmp/w/psl; U=http://www.example.com/page/$1.html
one() { /tmp/w/ft/server $1 0 & S=$!; sleep .3; }
( /tmp/w/ft/server 8461 & S=$!; sleep .4; NODE_PATH=$(npm root -g) node /tmp/w/ft/srv.js $U 8461 2>&1 | grep -v "^Failed to\|^OTS\|^Access to\|^Slow\|^Loading\|^Refused\|^Connecting" > /tmp/w/ft/sv-$1.a; curl -s -m 5 http://127.0.0.1:8461/quit >/dev/null; kill $S 2>/dev/null ) &
( /tmp/w/ft/server 8462 & S=$!; sleep .4; OMG_FONTS=/tmp/w/psl/tools/draw/fonts timeout 40 /tmp/w/svg/browser --console --dump --wait 8000 --proxy 127.0.0.1:8462 $U 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE\|^<html>/,$d' > /tmp/w/ft/sv-$1.b; curl -s -m 5 http://127.0.0.1:8462/quit >/dev/null; kill $S 2>/dev/null ) & wait
diff -a /tmp/w/ft/sv-$1.a /tmp/w/ft/sv-$1.b | cut -c1-400 | head -${2:-60}; echo "$(wc -l < /tmp/w/ft/sv-$1.a) lines"
