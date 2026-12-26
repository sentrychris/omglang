# kk.sh KEYSFILE PAGE WANT [LINES] [OPTS]: page with keys, against want
cd /tmp/w/stack; K="$(tr '\n\r' '  ' < tests/browser/pages/js/$1)"; p=$2; w=$3; n=${4:-20}; shift 4
OMG_FONTS=tools/draw/fonts timeout 60 /tmp/w/jb/browser --console --dump --wait 3000 --page-only --size 1000x600 "$@" --keys "$K" tests/browser/pages/js/$p.html 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE/,$d;/^<html>/,$d'  > /tmp/w/jb/kk.out; diff <(tr -d '\r' < tests/browser/want/js-$w.txt) /tmp/w/jb/kk.out | head -$n | cut -c1-200
