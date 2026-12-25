# traceroute to this machine itself: that is one hop. How long it takes is different
# each time.
same() { sed 's/  [0-9][0-9]*\.[0-9][0-9][0-9] ms/  N ms/g'; }
t() { echo "\$ traceroute $*"; traceroute "$@" > said; echo "= $?" >> said; same < said; }
t -n 127.0.0.1
t localhost
t -n localhost
t -4 -q 1 localhost
t -n -q 10 -N 3 127.0.0.1
t -n -m 1 -p 40000 127.0.0.1 28
t -n 127.0.0.1 9000
t -n -F 127.0.0.1 1400
t -n -s 127.0.0.1 127.0.0.2
echo "-- nobody that far away"
t -n -f 4 -m 5 -q 2 127.0.0.1
echo "-- mistakes"
traceroute no.such.machine.invalid; echo "= $?"
traceroute -m 256 127.0.0.1; echo "= $?"
traceroute 127.0.0.1 70000; echo "= $?"
