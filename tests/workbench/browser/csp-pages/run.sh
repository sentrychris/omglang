#!/bin/bash
# run.sh SEED N PORT
cd /tmp/w/cspd2; python3 stories.py $1 $2 > s$1.txt
python3 server.py $3 s$1.txt & a=$!; python3 server.py $(($3+1)) s$1.txt & b=$!; sleep 0.4
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy -u NO_PROXY -u no_proxy"
$E timeout 200 node chrom.js $3 $2 > c$1.txt & c=$!; $E python3 ours.py $(($3+1)) $2 /tmp/w/sopdiff/browser > o$1.txt; wait $c; kill $a $b
python3 cmp.py $1 60
