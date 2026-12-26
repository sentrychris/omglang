# pt.sh NAME [lines] [opts]: page test against tests/browser/want/js-NAME.txt
cd /tmp/w/stack; n=$1; l=${2:-12}; shift; shift
timeout 60 /tmp/w/jb/browser --profile /tmp/w/jb/prof --console --dump --wait 3000 "$@" tests/browser/pages/js/$n.html 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > /tmp/w/jb/$n.out; diff <(tr -d '\r' < tests/browser/want/js-$n.txt) /tmp/w/jb/$n.out | head -$l | cut -c1-230
