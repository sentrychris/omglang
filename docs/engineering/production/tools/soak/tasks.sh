cd /root/soak3; export NO_PROXY=localhost,127.0.0.1 no_proxy=localhost,127.0.0.1
./backend 18601 > b1.out 2>&1 & echo $! > b1.pid
./backend 18602 7 > b2.out 2>&1 & echo $! > b2.pid
sleep 0.5
./gateway 18600 http://127.0.0.1:18601 http://127.0.0.1:18602 > g.out 2>&1 & echo $! > g.pid
sleep 0.5
L="/root/work/load/load -d 60m"
$L -c 50 -rate 300 -url 'http://127.0.0.1:18600/product/{n}?delay=20' > kept.txt 2>&1 &
$L -c 20 -rate 100 -fresh -url 'http://127.0.0.1:18600/product/{n}' > fresh.txt 2>&1 &
$L -c 1 -rate 10 -url 'http://127.0.0.1:18600/health' > health.txt 2>&1 &
end=$((SECONDS+3610)); n=0
while [ $SECONDS -lt $end ]; do
  n=$((n+1)); [ $((n%5)) = 0 ] && timeout 50 python3 -I leave.py > leave.out 2>&1
  echo "== $(date +%H:%M:%S)"; for p in g b1 b2; do q=$(cat $p.pid); echo "$p $(grep -E 'VmHWM|VmRSS' /proc/$q/status | tr -s '\t \n' ' ') fds $(ls /proc/$q/fd | wc -l) cpu $(awk '{print ($14+$15)/100}' /proc/$q/stat)"; done; sleep 60; done > mem.txt
