# host asks a small name server (nameserver.omg) that has names below "test".
nameserver 47031 > /dev/null &
waits() { ss -uln | grep ":47031 " > /dev/null; }
tries=0; until waits; do [ $tries -lt 100 ] || break; sleep 0.1; tries=$((tries+1)); done
# what comes first is always the same, about the server that was named
t() { echo "\$ host $*"; host -p 47031 "$@" 127.0.0.1 > said; echo "= $?" >> said; sed 1,5d said; }
echo "\$ host one.test"; host -p 47031 one.test 127.0.0.1; echo "= $?"
t both.test
t six.test
t alias.test
t nomail.test
t empty.test
t none.test
t 192.0.2.1
t 2001:db8::6
t 192.0.2.77
echo "-- one kind"
t -t a both.test
t -t AAAA both.test
t -t mx both.test
t -t cname alias.test
t -t a alias.test
t -t txt text.test
t -t ns test
t -t soa test
t -t srv _ldap._tcp.test
t -t ptr 1.2.0.192.in-addr.arpa
t -t TYPE4711 strange.test
t -t caa caa.test
t -t txt one.test
echo "-- a name with a dot at the end"
t one.test.
echo "-- when it does not go well"
t broken.test
t refused.test
t -t txt large.test
t -T -t a one.test
t -r -t a one.test
t -t a lies.test | tail -n 2
t -t a second-try.test | tail -n 2
echo "-- nobody there"
silence() { host "$@" 127.0.0.1 > said; echo "= $?"; grep -o 'no servers could be reached' said; }
silence -p 47031 -W 1 -R 0 -t a silent.test
silence -p 47032 -W 1 one.test
host -W 1 -t nosuchkind one.test 127.0.0.1; echo "= $?"
host -p 47031 end.test 127.0.0.1 > /dev/null
wait
