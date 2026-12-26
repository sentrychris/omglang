# two.sh FILE [LINES]: console of a page in both browsers, and what differs
export NODE_PATH=$(npm root -g); cd /tmp/w/idl
node tool/con.js $(realpath $1) 6000 > qa.txt &
timeout 60 /tmp/w/svg/browser --console --dump --wait 9000 --page-only --size 1280x720 $1 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > qb.txt
wait; diff qa.txt qb.txt > qd.txt; head -${2:-60} qd.txt | cut -c1-${3:-160}; wc -l qa.txt qd.txt | head -2
