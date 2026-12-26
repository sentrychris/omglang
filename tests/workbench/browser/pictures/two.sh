# two.sh PAGE [LINES] [MS]: as prox.sh, results in /tmp/w/pics/{a,b}.txt; same size of the window
cd /tmp/w/psl; export NODE_PATH=$(npm root -g); W=/tmp/w/mod; O=${OUT:-/tmp/w/pics}; P=${PORT:-18571}; mkdir -p $O
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy"
one() { $E $W/server $1 > /dev/null 2>&1 & s=$!; sleep 0.3; shift; $E timeout 100 "$@"; kill $s; }
if [ -z "$OURS" ]; then one $P node /tmp/w/pics/page.js http://www.example.com/page/"$1" $P > $O/a.txt & fi
one $((P+1)) /tmp/w/svg/browser --console --dump --size 1292x762 --wait ${3:-25000} --proxy 127.0.0.1:$((P+1)) http://www.example.com/page/"$1" 2>&1 | sed '/^<!DOCTYPE\|^<html>/,$d' > $O/b.txt
wait; diff $O/a.txt $O/b.txt | head -${2:-60}; wc -l < $O/a.txt
