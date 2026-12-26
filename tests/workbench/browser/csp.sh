#!/bin/bash
# page.sh: csp.html in both
cd /tmp/w/psl
/tmp/w/sopdiff/server 18575 & s=$!
sleep 0.3
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy"
$E timeout 40 node /tmp/w/sopdiff/page.js http://www.example.com/page/csp.html 18575 > /tmp/w/sopdiff/w3.txt
$E timeout 40 /tmp/w/sopdiff/browser --console --dump --wait 8000 --proxy 127.0.0.1:18575 http://www.example.com/page/csp.html 2>&1 | sed '/^<html>/,$d' | grep -v '^Could not \(load the script\|fetch\)\|^The rules of this page do not' > /tmp/w/sopdiff/g3.txt
kill $s
wc -l /tmp/w/sopdiff/w3.txt; diff /tmp/w/sopdiff/w3.txt /tmp/w/sopdiff/g3.txt && echo same
