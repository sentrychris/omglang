export PATH=/usr/bin:/bin:/usr/sbin:/usr/lib/postgresql/16/bin HOME=/tmp TERM=xterm LC_ALL=C TZ=UTC
mkdir -p /tmp /etc; chmod 1777 /tmp; cd /tmp
printf 'root:x:0:0:root:/:/bin/bash\nada:x:1000:1000:Ada:/tmp:/bin/bash\nwww-data:x:33:33:www:/tmp:/bin/sh\nnobody:x:65534:65534:nobody:/:/bin/sh\n' > /etc/passwd
printf 'root:x:0:\nada:x:1000:\nwww-data:x:33:\nnogroup:x:65534:\n' > /etc/group
[ -e /etc/hosts ] || echo "127.0.0.1 localhost" > /etc/hosts
step() { echo "== $*"; }

redis() {
step redis
mkdir -p r; R="redis-cli -p 6400"
redis-server --port 6400 --dir /tmp/r --logfile /tmp/r/log --io-threads 2 --save "" --appendonly yes > /dev/null 2>&1 &
for i in $(seq 100); do $R ping > /dev/null 2>&1 && break; sleep 0.1; done
$R ping; $R set a 1; $R incr a; $R lpush l x y z; $R lrange l 0 -1; $R hset h f 1 g 2; $R hgetall h | sort
$R eval 'local s=0 for i=1,1000 do s=s+i end return s' 0
for i in $(seq 200); do echo "set k$i $i"; done | $R | sort | uniq -c 2>/dev/null
$R dbsize; $R bgsave; for i in $(seq 100); do [ "$($R info persistence | tr -d '\r' | grep rdb_bgsave_in_progress)" = rdb_bgsave_in_progress:0 ] && break; sleep 0.1; done
$R info persistence | tr -d '\r' | grep last_bgsave_status; $R bgrewriteaof; sleep 1; $R info persistence | tr -d '\r' | grep 'aof_last_bgrewrite\|aof_last_write'
$R shutdown; wait; ls r | sort
redis-server --port 6400 --dir /tmp/r --logfile /tmp/r/log --appendonly yes --save "" > /dev/null 2>&1 &
for i in $(seq 100); do $R ping > /dev/null 2>&1 && break; sleep 0.1; done
$R dbsize; $R get k77; $R shutdown nosave; wait
grep -i "warn\|error\|fail" r/log | cut -d' ' -f6- | sort -u | head -5
}

get() { exec 5<> /dev/tcp/127.0.0.1/8080; printf "GET $1 HTTP/1.1\r\nHost: x\r\nConnection: close\r\n$2\r\n" >&5; cat <&5 > got; exec 5>&-; }
heads() { sed '/^\r$/q' got | tr -d '\r' | grep -v '^Date\|^Last-Mod\|^ETag' ; }
body() { sed '1,/^\r$/d' got; }
web() {
step nginx
mkdir -p ng www/sub; for i in $(seq 20000); do echo "line $i"; done > www/big.txt; echo hello > www/index.html; echo x > www/sub/f.txt; chmod 777 ng
nginx -t 2>&1 | tail -2
nginx
get / ; heads; body
get /big.txt ; heads; body | md5sum
get /big.txt "Range: bytes=100000-100019\r\n" ; heads; body; echo
get /none ; heads | head -1
get /p/sub/ ; heads | head -1; grep -c f.txt got
get /p/big.txt ; heads; body | md5sum; get /p/big.txt; heads | grep Cache; body | md5sum
get /big.txt "Accept-Encoding: gzip\r\n" ; heads | grep -i 'enc'
for i in 1 2 3 4 5 6 7 8; do (exec 5<> /dev/tcp/127.0.0.1/8080; printf "GET /big.txt HTTP/1.0\r\n\r\n" >&5; sed '1,/^\r$/d' <&5 | md5sum) & done | sort | uniq -c 2>/dev/null; wait
echo new > www/index.html; nginx -s reload; sleep 1; get /; body
nginx -s quit; for i in $(seq 50); do [ -e ng/pid ] || break; sleep 0.1; done; ls ng/pid 2>&1
wc -l < ng/access.log; grep -v 'notice\|\[info\]' ng/error.log | sed 's/^[^ ]* [^ ]* //; s/[0-9]*#[0-9]*//' | head -5
}

sql() {
step postgres
A="as-user 1000 1000 1000"; mkdir -p pg; chown 1000:1000 pg; chmod 700 pg
$A initdb -D /tmp/pg -U ada -A trust --no-locale -E UTF8 > pg.init 2>&1; echo "initdb $?"; grep -v '^$\|pg_ctl' pg.init | tail -${1:-3}
$A pg_ctl -D /tmp/pg -o "-k /tmp -p 5455 -c listen_addresses=127.0.0.1 -c max_connections=20" -l /tmp/pg/log -w -t 120 start | tail -1
Q="$A psql -h /tmp -p 5455 -U ada -d postgres -At"
$Q -c "select 1+1" -c "create table t(a int primary key, b text)" -c "insert into t select i, md5(i::text) from generate_series(1,20000) i" -c "select count(*), sum(a), min(b), max(b) from t" -c "create index on t(b)" -c "select a from t where b=md5('777')" -c "vacuum analyze t"
$Q -c "begin; update t set b='x' where a<100; rollback;" -c "select count(*) from t where b='x'" -c "do \$\$ begin for i in 1..100 loop insert into t values(100000+i,'p'); end loop; end \$\$" -c "select count(*) from t"
$Q -c "set max_parallel_workers_per_gather=2; set min_parallel_table_scan_size=0; set parallel_setup_cost=0; set parallel_tuple_cost=0; select count(*) from t where b like '%a%'"
$A psql -h 127.0.0.1 -p 5455 -U ada -d postgres -At -c "select 'by tcp'" -c "select now() > '2020-01-01'" -c "show data_directory"
for i in 1 2 3 4; do $Q -c "insert into t select $i*1000000+i, 'c' from generate_series(1,500) i" & done | sort | uniq -c 2>/dev/null; wait; $Q -c "select count(*) from t where b='c'"
$A pg_ctl -D /tmp/pg -m immediate stop | tail -1
$A pg_ctl -D /tmp/pg -o "-k /tmp -p 5455 -c listen_addresses=" -l /tmp/pg/log -w -t 120 start | tail -1
$Q -c "select count(*) from t" -c "select count(*) from t where b='c'"; $A pg_dump -h /tmp -p 5455 -U ada -t t postgres | md5sum | wc -l
$A pg_ctl -D /tmp/pg -m fast stop | tail -1
grep -i "fatal\|panic\|warning\|error" pg/log | sed 's/^.*\] //' | sort -u | head
}
for t in ${*:-redis web sql}; do $t; done
echo serve done
