cd /root/soak2; export NO_PROXY=localhost,127.0.0.1 no_proxy=localhost,127.0.0.1
./server -c shop.toml > server.out 2> server.err & echo $! > server.pid
./hook 8282 10 /home/user/all/tests/work/pki/site.pem /home/user/all/tests/work/pki/site.key > hook.out 2>&1 & echo $! > hook.pid
sleep 1
sleep 7000 | ./worker -c shop.toml -n 2 > worker.out 2>&1 &
sleep 0.5; pgrep -f "^./worker -c shop.toml -n 2" | head -1 > worker.pid
python3 - <<'Q'
import sqlite3
c=sqlite3.connect('/root/soak2/shop.db',timeout=5); c.execute("insert into products(sku,name,cents,stock) values('tea','Tee',450,1000000000),('cup','Cup',1250,1000000000)"); c.commit()
Q
L="/root/work/load/load -ca /home/user/all/tests/work/pki/ca.pem -d 105m"
$L -c 20 -rate 100 -url 'https://localhost:8281/api/orders' -post '{"customer":"c{n}","request":"{u}","lines":[{"sku":"tea","amount":1},{"sku":"cup","amount":2}]}' > orders.txt 2>&1 &
$L -c 20 -rate 60 -fresh -url 'https://localhost:8281/api/products?count=50' > lists.txt 2>&1 &
$L -c 5 -rate 20 -fresh -resume -url 'https://localhost:8281/' > pages.txt 2>&1 &
end=$((SECONDS+6320))
while [ $SECONDS -lt $end ]; do echo "== $(date +%H:%M:%S)"; for p in $(pgrep -f "^./(server|worker|hook) "); do echo "$p $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-24) $(grep -E 'VmHWM|VmRSS' /proc/$p/status | tr -s '\t \n' ' ') fds $(ls /proc/$p/fd | wc -l) cpu $(awk '{print ($14+$15)/100}' /proc/$p/stat)"; done; curl -s -m 5 --cacert /home/user/all/tests/work/pki/ca.pem https://localhost:8281/api/counts; echo; curl -s -m 5 --cacert /home/user/all/tests/work/pki/ca.pem https://localhost:8282/; echo; sleep 60; done > mem.txt
