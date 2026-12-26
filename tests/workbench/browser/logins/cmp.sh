# cmp.sh EXTRA SEED...: both browsers walk the same way; what the servers heard is compared
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY all_proxy
export NODE_PATH=$(npm root -g)
cd /tmp/w/lg; mkdir -p o; rm -f o/*
[ -f pids ] && kill $(cat /tmp/w/lg/pids) 2>/dev/null; sleep 0.3
node srv.js 8790 > s0.out 2>&1 & echo $! > pids
node srv.js 8791 > s1.out 2>&1 & echo $! >> pids
sleep 0.7
extra=$1; shift
node cr.js "$extra" "$@"
for s in "$@"; do
  /tmp/w/svg/browser --dump --wait 6000 "http://127.0.0.1:8790/?page=$s.0$extra" > o/$s.d 2>&1
  (curl -s http://127.0.0.1:8790/log; echo; echo ==; curl -s http://127.0.0.1:8791/log) > o/$s.o
  cmp -s o/$s.c o/$s.o && echo "$s same $(wc -l < o/$s.c)" || { echo "$s differs"; diff o/$s.c o/$s.o | head -${SHOW:-6}; }
done
