n=$1; u=$2
unset HTTP_PROXY http_proxy
s=$(date +%s.%N)
timeout 50 ./browser --verbose --console --size 1200x900 --proxy ${HTTPS_PROXY#http://} --ca-file /root/.ccr/ca-bundle.crt --screenshot out/$n.png --wait 1500 "$u" > out/$n.log 2>&1
r=$?
e=$(date +%s.%N)
printf '%s\t%s\t%.1f\t%s\t%s\n' $n $r $(echo "$e - $s" | bc) "$(stat -c %s out/$n.png 2>/dev/null)" "$(grep -c . out/$n.log)"
