# bench.sh: how fast Redis, nginx and PostgreSQL are here. The numbers are the programs' own.
export PATH=/usr/bin:/bin:/usr/sbin:/usr/lib/postgresql/16/bin HOME=/tmp TERM=dumb LC_ALL=C TZ=UTC
mkdir -p /tmp /etc; chmod 1777 /tmp; cd /tmp
printf 'root:x:0:0:root:/:/bin/bash\nada:x:1000:1000:Ada:/tmp:/bin/bash\nwww-data:x:33:33:www:/tmp:/bin/sh\n' > /etc/passwd
printf 'root:x:0:\nada:x:1000:\nwww-data:x:33:\nnogroup:x:65534:\n' > /etc/group
[ -e /etc/hosts ] || echo "127.0.0.1 localhost" > /etc/hosts
P=${2:-1}
now() { local t=$EPOCHREALTIME; echo $(( ${t%.*} * 1000 + 10#${t#*.} / 1000 )); }
took() { local a=$(now); "${@:2}" > /dev/null 2>&1; echo "$1: $(( $(now) - a )) ms"; }
programs() { local i; for ((i=0;i<200;i++)); do /usr/bin/id > /dev/null; done; }
forks() { local i; for ((i=0;i<500;i++)); do (:); done; }
pipes() { dd if=/dev/zero bs=4096 count=20000 2>/dev/null | cat > /dev/null; }
small() { local i; for ((i=0;i<1000;i++)); do echo $i > f/$i; done; }
shellpart() {
mkdir -p f; took "200 programs" programs; took "500 subshells" forks; took "80 MB through a pipe" pipes
took "1000 small files" small; took "their names and sizes" ls -l f; took "read them" cat f/*; took "remove them" rm -r f
took "write 32 MB and fsync" dd if=/dev/zero of=big bs=65536 count=512 conv=fsync; took "read it" cat big; rm big
}
redis() {
mkdir -p r; redis-server --port 6400 --dir /tmp/r --logfile /tmp/r/log --save "" > /dev/null 2>&1 &
for i in $(seq 100); do redis-cli -p 6400 ping > /dev/null 2>&1 && break; sleep 0.1; done
redis-benchmark -p 6400 -n $((4000*P)) -c 20 -t ping_mbulk,set,get,lpush,lrange_100 --csv 2>&1 | tr -d '"' | cut -d, -f1,2,3 | tail -n +2 | sed 's/^/redis /'
redis-benchmark -p 6400 -n $((30000*P)) -c 20 -P 16 -t set,get --csv 2>&1 | tr -d '"' | cut -d, -f1,2,3 | tail -n +2 | sed 's/^/redis by 16 /'
redis-cli -p 6400 shutdown nosave; wait
}
web() {
mkdir -p ng www/sub; for i in $(seq 20000); do echo "line $i"; done > www/big.txt; echo hello > www/index.html; chmod 777 ng
nginx; sleep 0.5
for t in "small:-n $((1000*P)) -c 10:/" "small, one connection:-k -n $((3000*P)) -c 10:/" "209 KB:-k -n $((300*P)) -c 4:/big.txt"; do
IFS=: read a b c <<< "$t"; ab -q $b http://127.0.0.1:8080$c 2>&1 | grep 'Requests per\|Failed' | tr -s ' ' | cut -d' ' -f1-4 | sed "s/^/nginx $a /"; done
nginx -s quit 2>/dev/null; sleep 0.5
}
sql() {
A="as-user 1000 1000 1000"; mkdir -p pg; chown 1000:1000 pg; chmod 700 pg
took "initdb" $A initdb -D /tmp/pg -U ada -A trust --no-locale -E UTF8
$A pg_ctl -D /tmp/pg -o "-k /tmp -p 5455 -c listen_addresses= -c max_connections=20" -l /tmp/pg/log -w -t 120 start > /dev/null
B="$A pgbench -h /tmp -p 5455 -U ada postgres"
took "pgbench -i" $B -i -s 1 -q
$B -S -c 4 -T $((8*P)) 2>&1 | grep ^tps | sed 's/^/postgres reading /; s/(.*//'
$B -c 4 -T $((8*P)) 2>&1 | grep ^tps | sed 's/^/postgres writing /; s/(.*//'
$A pg_ctl -D /tmp/pg -m fast stop > /dev/null
}
for t in ${1:-shellpart redis web sql}; do $t; done
echo bench done
