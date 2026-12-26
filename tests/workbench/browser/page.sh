#!/bin/bash
# page.sh: sites.html in both
cd /tmp/w/psl
/tmp/w/sopdiff/server 18555 & s=$!
sleep 0.3
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy"
$E timeout 40 node /tmp/w/sopdiff/page.js http://www.example.com/page/sites.html 18555 > /tmp/w/sopdiff/want.txt
$E timeout 40 /tmp/w/sopdiff/browser --console --dump --wait 8000 --proxy 127.0.0.1:18555 http://www.example.com/page/sites.html 2>&1 | sed '/^<html>/,$d' | grep -v '^Could not \(load the script\|fetch\)\|^The rules of this page do not' > /tmp/w/sopdiff/got.txt
kill $s
wc -l /tmp/w/sopdiff/want.txt; diff /tmp/w/sopdiff/want.txt /tmp/w/sopdiff/got.txt && echo same
