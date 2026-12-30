#!/bin/bash
# one.sh NAME URL [SECONDS]: a site in our browser; prints name, exit code, seconds, size of picture, lines of console
cd /tmp/w/live; n=$1; u=$2
unset HTTP_PROXY http_proxy
s=$(date +%s%N)
timeout ${3:-45} ${B:-/tmp/w/browser} --verbose --console --size 1200x900 --proxy ${HTTPS_PROXY#http://} --ca-file /root/.ccr/ca-bundle.crt --screenshot ${O:-out}/$n.png --wait 1500 "$u" > ${O:-out}/$n.log 2>&1
r=$?
e=$(date +%s%N)
printf '%-14s %3s %5d.%ds %8s %4s\n' $n $r $(( (e-s)/1000000000 )) $(( (e-s)/100000000%10 )) "$(stat -c %s ${O:-out}/$n.png 2>/dev/null)" "$(grep -c . ${O:-out}/$n.log)"
