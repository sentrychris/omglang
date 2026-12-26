# prox.sh PAGE [LINES]: a page of tests/browser/pages/js through the server that plays every site, in both browsers
cd /tmp/w/psl; export NODE_PATH=$(npm root -g); W=/tmp/w/mod
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy"
one() { $E $W/server $1 > /dev/null 2>&1 & s=$!; sleep 0.3; shift; $E timeout 30 "$@"; kill $s; }
one 18571 node $W/tool/page.js http://www.example.com/page/$1 18571 > $W/qa.txt &
one 18572 /tmp/w/svg/browser --console --dump --wait 8000 --proxy 127.0.0.1:18572 http://www.example.com/page/$1 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' | grep -v '^    at \|^Could not load the\|^Failed to load mod\|^Ignored an import\|^An import map\|^A script has no' > $W/qb.txt
wait; diff $W/qa.txt $W/qb.txt | head -${2:-60}; wc -l < $W/qa.txt
