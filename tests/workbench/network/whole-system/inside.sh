said=/tmp/said-ada
say() { echo "test: $*" > /dev/kmsg; }
until grep -q -e 'dialog "Welcome"' /tmp/said-desktop 2> /dev/null; do sleep 0.2; done
say login
until grep -q 'button "Programs"' $said 2> /dev/null; do sleep 0.2; done
say desktop
service > /check/services 2>&1
n=0
while :; do
    n=$((n + 1))
    { tail -n 14 $said; echo "--"; omg-wifi; echo "--"; head -n 4 /proc/net/status; tail -n 4 /var/log/wifi.log; } > /tmp/both 2>&1
    while IFS= read -r l; do say "$n $l"; done < /tmp/both
    sleep 3
    if [ -e /tmp/do ]; then mv /tmp/do /tmp/doing; /bin/sh /tmp/doing > /tmp/did 2>&1; while IFS= read -r l; do say "did $l"; done < /tmp/did; fi
done
