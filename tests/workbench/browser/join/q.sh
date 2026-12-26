# q.sh: starts quick.sh, waits (at most 42 s) and prints only counts
if [ "$1" = go ]; then /tmp/w/j3/quick.sh start >/dev/null 2>&1; fi
/tmp/w/j3/quick.sh wait ${2:-38} 0 2>&1 | grep -E "^[1-4]:" | cut -c1-120
