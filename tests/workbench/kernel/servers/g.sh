export PATH=/usr/bin:/bin HOME=/tmp TERM=dumb LC_ALL=C
mkdir -p /tmp/r; cd /tmp
redis-server --port 6400 --dir /tmp/r --logfile /tmp/r/log --save "" > /dev/null 2>&1 &
for i in $(seq 100); do redis-cli -p 6400 ping > /dev/null 2>&1 && break; sleep 0.1; done
echo now; redis-benchmark -p 6400 -n ${1:-60000} -c ${3:-10} -t ${2:-get} --csv; echo over
sleep 2; echo end
