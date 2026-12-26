until_it() { tries=0; until "$@" > /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
has() { ip addr | grep "$1"; }
net 10.4.0.2/24 10.4.0.1
until_it has 'inet 10.4.0.2/24'
t() { echo "\$ $*"; "$@" 2>&1; echo "= $?"; }
t ping -c 3 -i 0.2 10.3.0.2
t ping -c 2 -i 0.2 -t 1 10.3.0.2
t ping -c 2 -i 0.2 -t 2 10.3.0.2
t ping -c 2 -i 0.2 -M do -s 1400 10.3.0.2
t ping -c 1 -M do -s 2000 10.3.0.2
t ping -c 1 -s 3000 10.3.0.2
t ping -c 1 10.9.0.1
t ping -c 3 -i 0.2 10.3.0.77
t traceroute -n 10.3.0.2
t traceroute -n -I 10.3.0.2
t traceroute -n -F 10.3.0.2 1450
t traceroute -n -q 2 10.9.0.1
t traceroute -n -m 4 -w 1 10.3.0.77
t traceroute -n 10.3.0.2 4000
echo hello | t nc -u -w 1 10.3.0.2 5000
seq 1 1000 | t nc -N 10.3.0.2 5001
t ping -f 10.3.0.2
