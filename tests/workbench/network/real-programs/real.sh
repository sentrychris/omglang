# real.sh PART...: well-known programs on the network of this machine. One line for each question.
export PATH=/usr/bin:/bin:/usr/sbin HOME=/root TERM=dumb LC_ALL=C TZ=UTC PYTHONDONTWRITEBYTECODE=1 GIT_EXEC_PATH=/usr/lib/git-core GIT_PAGER=cat
mkdir -p /tmp /root /run /var/run /var/empty /etc/ssh /run/sshd; chmod 1777 /tmp; chmod 700 /root; cd /tmp
[ -e /etc/passwd.done ] || { printf 'root:x:0:0:root:/root:/usr/bin/bash\nsshd:x:100:65534::/run/sshd:/bin/false\nada:x:1000:1000:Ada:/tmp:/usr/bin/bash\nnobody:x:65534:65534:nobody:/:/bin/false\n' > /etc/passwd; printf 'root:x:0:\nada:x:1000:\nnogroup:x:65534:\n' > /etc/group; touch /etc/passwd.done; }
printf '127.0.0.1 localhost four.test\n::1 localhost ip6-localhost six.test\n' > /etc/hosts
q() { local n="$1" r; shift; r=$(timeout ${LIMIT:-15} "$@" 2>&1 < /dev/null); local e=$?; echo "$r" | head -${MAX:-90} | while IFS= read -r l; do echo "real $n: $l"; done; echo "real $n = $e"; }
b() { "$@" > /tmp/log.${1##*/}.$RANDOM 2>&1 < /dev/null & kids="$kids $!"; }
up() { local i; for ((i=0;i<${2:-100};i++)); do nc -z 127.0.0.1 $1 2>/dev/null && return 0; sleep 0.1; done; echo "real port $1 does not open"; for i in /tmp/log.*; do echo "real $i: $(tail -3 $i)"; done; }
down() { kill $kids 2>/dev/null; sleep 0.3; kill -9 $kids 2>/dev/null; wait $kids 2>/dev/null; kids=; rm -f /tmp/log.*; }
files() { [ -d /tmp/w ] && return; mkdir -p /tmp/w/sub; seq 100000 > /tmp/w/big.txt; echo hello > /tmp/w/a.txt; head -c 3000000 /dev/zero | tr '\0' 'x' > /tmp/w/sub/x.bin; }

web() { files; cd /tmp/w; b python3 -m http.server 8001 --bind 127.0.0.1; b python3 -m http.server 8002 --bind ::1; cd /tmp; up 8001
q curl curl -s http://127.0.0.1:8001/a.txt
q curl-big bash /usr/bin/sumof curl -s http://127.0.0.1:8001/big.txt
q curl-name curl -s http://four.test:8001/a.txt
q curl-localhost curl -s http://localhost:8001/a.txt
q curl-six curl -s 'http://[::1]:8002/a.txt'
q curl-head bash -c 'curl -sI http://127.0.0.1:8001/a.txt | grep -v "^Date\|^Last" | tr -d "\r"'
q curl-refused curl -s http://127.0.0.1:8009/
q curl-many bash -c 'curl -s --parallel --parallel-max 20 $(for i in $(seq 40); do echo "-o /tmp/o$i http://127.0.0.1:8001/sub/x.bin"; done); cat /tmp/o[0-9]* | md5sum; rm /tmp/o[0-9]*'
q curl-range curl -s -m 5 -w '%{http_code} %{size_download} %{num_connects} %{remote_ip} %{local_ip}\n' -o /dev/null http://127.0.0.1:8001/big.txt
q wget bash /usr/bin/sumof wget -q -O- http://127.0.0.1:8001/big.txt
q wget-tree bash -c 'cd /tmp; rm -rf wt; mkdir wt; cd wt; wget -q -r -np http://127.0.0.1:8001/; find . -type f | sort | xargs cksum'
q w3m w3m -dump http://127.0.0.1:8001/a.txt
q python-url python3 -c 'import urllib.request as u; r=u.urlopen("http://localhost:8001/a.txt"); print(r.status, r.read())'
b lighttpd -D -f /tmp/li.conf; b haproxy -f /tmp/ha.conf -db; b tinyproxy -d -c /tmp/ti.conf; up 8003; up 8004; up 8005
q lighttpd bash /usr/bin/sumof curl -s http://127.0.0.1:8003/big.txt
q haproxy bash /usr/bin/sumof curl -s http://127.0.0.1:8004/big.txt
q haproxy-many bash -c 'for i in $(seq 30); do curl -s http://127.0.0.1:8004/a.txt; done | sort | uniq -c'
q tinyproxy bash /usr/bin/sumof curl -s -x http://127.0.0.1:8005 http://127.0.0.1:8001/big.txt
down; }

tls() { files; cd /tmp; [ -e k.pem ] || openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout k.pem -out c.pem -days 30 -subj /CN=localhost -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' > /dev/null 2>&1; ls -l c.pem | cut -c1-10; cat k.pem c.pem > kc.pem
b openssl s_server -accept 8443 -key k.pem -cert c.pem -WWW; b stunnel4 /tmp/st.conf; b python3 -m http.server 8001 --bind 127.0.0.1; up 8443; up 8444; up 8001
q curl-tls curl -s --cacert c.pem https://localhost:8443/w/a.txt
q curl-unknown curl -s https://localhost:8443/w/a.txt
q stunnel bash /usr/bin/sumof curl -s --cacert c.pem https://localhost:8444/w/big.txt
q s_client bash -c 'printf "GET /w/a.txt HTTP/1.0\r\n\r\n" | openssl s_client -quiet -connect 127.0.0.1:8443 -CAfile c.pem 2>/dev/null | tail -1'
q python-tls python3 -c 'import ssl,urllib.request as u; print(u.urlopen("https://localhost:8444/w/a.txt", context=ssl.create_default_context(cafile="/tmp/c.pem")).read())'
down; }

python() { cd /tmp
q asyncio python3 /py.py asyncio
q threads python3 /py.py threads
q selectors python3 /py.py selectors
q udp python3 /py.py udp
q options python3 /py.py options
q info python3 /py.py info
q names python3 /py.py names
q unix python3 /py.py unix
q fork python3 /py.py fork
q many python3 /py.py many
q errors python3 /py.py errors
}

speed() { cd /tmp; b iperf3 -s -p 5201; up 5201; for o in "" "-R" "-P 4" "--bidir" "-6 -c ::1" "-u -b 20M" "-w 64K" "-l 100 -N" "-Z"; do q "iperf3 $o" bash -c "iperf3 -c 127.0.0.1 -p 5201 -t 1 $o -J | python3 /py.py iperf"; done; down; }

shell() { cd /tmp; files; mkdir -p /root/.ssh; [ -e /etc/ssh/ssh_host_ed25519_key ] || { ssh-keygen -q -t ed25519 -N '' -f /etc/ssh/ssh_host_ed25519_key; ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/id_ed25519; cp /root/.ssh/id_ed25519.pub /root/.ssh/authorized_keys; }
printf 'Port 2222\nPermitRootLogin yes\nUsePAM no\nSubsystem sftp internal-sftp\nPidFile none\nAllowTcpForwarding yes\n' > sshd.conf; b /usr/sbin/sshd -D -e -f /tmp/sshd.conf; up 2222; b python3 -m http.server 8001 --bind 127.0.0.1; up 8001
S="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"
q ssh ssh $S -p 2222 root@127.0.0.1 'echo from there; exit 3'
q ssh-six ssh $S -p 2222 root@::1 'echo $SSH_CLIENT | cut -d" " -f1'
q ssh-data bash -c "cat w/sub/x.bin | ssh $S -p 2222 root@127.0.0.1 cat | md5sum"
q scp bash -c "rm -rf back; scp $S -q -r -P 2222 root@127.0.0.1:/tmp/w back; cksum back/a.txt back/big.txt back/sub/x.bin"
q sftp bash -c "printf 'ls /tmp/w\nget /tmp/w/a.txt got.txt\n' | sftp $S -q -b - -P 2222 root@127.0.0.1; cat got.txt"
q tunnel bash -c "ssh $S -N -L 8010:127.0.0.1:8001 -R 8011:127.0.0.1:8001 -D 8012 -p 2222 root@127.0.0.1 & sleep 2; curl -s http://127.0.0.1:8010/w/a.txt; curl -s http://127.0.0.1:8011/w/a.txt; curl -s --socks5 127.0.0.1:8012 http://127.0.0.1:8001/w/a.txt; kill %1"
q master bash -c "ssh $S -M -S /tmp/ctl -f -N -p 2222 root@127.0.0.1; for i in 1 2 3; do ssh -S /tmp/ctl x echo again \$? ; done; ssh -S /tmp/ctl -O exit x"
q rsync-ssh bash -c "rm -rf rs; rsync -a -e 'ssh $S -p 2222' root@127.0.0.1:/tmp/w/ rs/; cksum rs/a.txt rs/big.txt rs/sub/x.bin; echo more >> w/a.txt; rsync -a -i -e 'ssh $S -p 2222' root@127.0.0.1:/tmp/w/ rs/; echo hello > w/a.txt"
printf '[w]\npath = /tmp/w\nuse chroot = no\nread only = yes\n' > rsyncd.conf; b rsync --daemon --no-detach --port 8873 --config /tmp/rsyncd.conf; up 8873
q rsyncd bash -c 'rm -rf rd; rsync -a rsync://127.0.0.1:8873/w/ rd/; cksum rd/a.txt rd/big.txt; rsync rsync://127.0.0.1:8873/'
rm -rf repo; git init -q repo; cd repo; git config user.email a@b.c; git config user.name A; for i in 1 2 3; do seq $((i*1000)) > f$i; git add f$i; git commit -q -m "number $i"; done; touch .git/git-daemon-export-ok; git update-server-info; cd ..
b git daemon --base-path=/tmp --port=9418 --reuseaddr; up 9418
q git-clone bash -c 'rm -rf gc; git clone -q git://127.0.0.1/repo gc; cd gc; git log --format=%s; cksum f*'
q git-ssh bash -c "rm -rf gs; GIT_SSH_COMMAND='ssh $S -p 2222' git clone -q root@127.0.0.1:/tmp/repo gs; cd gs; git log --format=%s | wc -l"
q git-http bash -c 'rm -rf gh; git clone -q http://127.0.0.1:8001/repo/.git gh; cd gh; git log --format=%s | wc -l'
down; }

small() { cd /tmp; b memcached -u root -l 127.0.0.1 -p 11211 -t 4; b mosquitto -p 1883; up 11211; up 1883
q memcached python3 /py.py memcached
q mosquitto bash -c 'mosquitto_sub -h 127.0.0.1 -t a/b -C 3 & sleep 1; for i in 1 2 3; do mosquitto_pub -h 127.0.0.1 -t a/b -m "news $i" -q 1; done; wait'
b dnsmasq -k -p 5353 -C /dev/null --no-resolv --no-hosts --address=/kitchen.test/10.1.2.3 --address=/kitchen.test/2001:db8::7 --txt-record=t.test,"some text" --mx-host=m.test,mail.test,5 -u root --listen-address=127.0.0.1 --bind-interfaces; sleep 1
q dig dig +short -p 5353 @127.0.0.1 kitchen.test
q dig-tcp dig +short +tcp -p 5353 @127.0.0.1 kitchen.test AAAA
q dig-txt dig +short -p 5353 @127.0.0.1 t.test TXT
q host host -p 5353 -t MX m.test 127.0.0.1
q nslookup nslookup -port=5353 kitchen.test 127.0.0.1
b socat TCP-LISTEN:8020,fork,reuseaddr EXEC:cat; b socat UDP-LISTEN:8021,fork EXEC:cat; b socat UNIX-LISTEN:/tmp/so,fork TCP:127.0.0.1:8020; b socat TCP6-LISTEN:8022,fork,reuseaddr SYSTEM:'cat;echo end'; up 8020; sleep 1
q socat bash -c 'echo one | socat - TCP:127.0.0.1:8020; echo two | socat -t1 - UDP:127.0.0.1:8021; echo three | socat - UNIX-CONNECT:/tmp/so; echo four | socat - TCP6:[::1]:8022; echo five | socat - TCP:127.0.0.1:8022'
q socat-pty bash -c 'echo six | socat - EXEC:"tr a-z A-Z",pty,raw,echo=0'
q nc bash -c '(echo to you | nc -l -N 8030 > nc1) & sleep 0.5; echo to me | nc -N 127.0.0.1 8030; wait; cat nc1'
q nc-udp bash -c 'nc -u -l -W 1 8031 > nc2 & sleep 0.5; echo datagram | nc -u -w 1 127.0.0.1 8031; wait; cat nc2'
q nc-ports bash -c 'nc -z -v 127.0.0.1 8018-8023 2>&1 | grep succeeded'
q nc-unix bash -c 'rm -f nu; (echo there | nc -l -N -U nu > nc3) & sleep 0.5; echo here | nc -N -U nu; wait; cat nc3'
q telnet bash -c '(sleep 1; echo hello; sleep 1) | telnet 127.0.0.1 8020 | tail -n +2'
q nmap bash -c 'nmap -n -Pn -sT -p 8000-8100 127.0.0.1 | grep "/tcp"'
down; }

tools() { cd /tmp; b nc -l -k 8040; b nc -l -k -u 8041; up 8040
q ip-addr bash -c 'ip addr show dev lo'
q ip-brief ip -br addr show dev lo
q ip-link bash -c 'ip link show dev lo'
q ip-route-get ip route get 127.0.0.1
q ip-json bash -c 'ip -j addr show dev lo | python3 -c "import json,sys; print(json.load(sys.stdin)[0][\"addr_info\"])"'
q ip-rule ip rule
q ip-neigh ip neigh show dev lo
q ss bash -c 'ss -Htln | sort'
q ss-udp bash -c 'ss -Huln | sort'
q ss-program bash -c 'ss -Htlnp | sed "s/pid=[0-9]*/pid=N/"'
q ss-info bash -c '(sleep 1 | nc 127.0.0.1 8040) & sleep 0.5; ss -Htin dport = 8040 | grep -o "cubic\|wscale:[0-9,]*\|mss:[0-9]*\|cwnd:[0-9]*" | sort -u; wait'
q ss-summary bash -c 'ss -s | head -2'
q netstat bash -c 'netstat -tuln | tail -n +3 | sort'
q ifconfig bash -c 'ifconfig lo | grep -v packets'
q route route -n
q ping bash -c 'ping -c 2 -i 0.2 127.0.0.1 | sed "s/time[= ].*//; /^rtt/d"'
q ping-six bash -c 'ping -c 1 ::1 | sed "s/time[= ].*//; /^rtt/d"'
q ping-size bash -c 'ping -c 1 -s 3000 -M dont 127.0.0.1 | grep received | sed "s/, time.*//"'
q traceroute bash -c 'traceroute -n 127.0.0.1 | sed "s/  .*//"'
q traceroute-icmp bash -c 'traceroute -n -I 127.0.0.1 | sed "s/  .*//"'
q traceroute-tcp bash -c 'traceroute -n -T -p 8040 127.0.0.1 | sed "s/  .*//"'
q mtr bash -c 'mtr -n -r -c 2 127.0.0.1 | tail -1 | cut -c1-38'
q tcpdump-list tcpdump -D
q tcpdump bash -c 'tcpdump -Z root -n -i lo -c 3 -t udp port 8041 & sleep 1; for i in 1 2 3; do echo $i | nc -u -w 0 127.0.0.1 8041; done; wait'
q nmap-syn bash -c 'nmap -n -Pn -sS -p 8038-8042 127.0.0.1 | grep "/tcp"'
q strace bash -c 'strace -f -e trace=socket,connect nc -z 127.0.0.1 8040 2>&1 | grep -v "^+++"'
q chrony bash -c 'chronyd -v | cut -c1-20'
down; }
sniff() { cd /tmp; export TZ=UTC; [ -d /mods ] && busybox insmod /mods/af_packet_diag.ko 2>/dev/null
b nc -l -k 8040; b nc -l -k -u 8041; up 8040; b socat TCP-LISTEN:8050,reuseaddr,fork EXEC:cat; b nc -l -u -k ::1 8060; up 8050
# hear OPTIONS... : what tcpdump writes while the line in $DO runs; what differs from run to run is taken out
hear() { tcpdump -Z root -n -t -l "$@" > heard 2> heard.err & local p=$! i; for i in $(seq 50); do grep -q "listening on" heard.err 2>/dev/null && break; sleep 0.1; done; sleep 0.2; eval "$DO" > /dev/null 2>&1; sleep 1.2; kill -INT $p 2>/dev/null; wait $p; cat heard; grep "packets" heard.err; }
tidy() { sed 's/127.0.0.1\.[3-6][0-9]\{4\}/127.0.0.1.P/g; s/::1\.[3-6][0-9]\{4\}/::1.P/g; s/seq [0-9]\{6,\}/seq S/; s/ack [0-9]\{6,\}/ack A/; s/val [0-9]* ecr [0-9]*/val V ecr E/; s/cksum 0x[0-9a-f]* ([^)]*)/cksum C/; s/ id [0-9]*, / id N, /; s/flowlabel 0x[0-9a-f]*/flowlabel F/'; }
export -f hear tidy
udp3='for i in 1 2 3; do echo $i | nc -u -w 0 127.0.0.1 8041; done'
tcp1='echo hello | nc -N 127.0.0.1 8050'
export udp3 tcp1
q heard-udp bash -c 'DO="$udp3" hear -i lo udp port 8041 | tidy'
q heard-any bash -c 'DO="$udp3" hear -i any udp port 8041 | tidy'
q heard-tcp bash -c 'DO="$tcp1" hear -i lo -S tcp port 8050 | tidy'
q heard-link bash -c 'DO="ping -c 1 127.0.0.1" hear -i lo -e icmp | tidy'
q heard-link-any bash -c 'DO="ping -c 1 127.0.0.1" hear -i any -e icmp | tidy'
q heard-long bash -c 'DO="$udp3" hear -i lo -vv udp port 8041 | tidy'
q heard-bytes bash -c 'DO="echo one | nc -u -w 0 127.0.0.1 8041" hear -i lo -XX -c 1 udp port 8041 | sed "s/0x00[12]0:.*//" | tidy'
q heard-six bash -c 'DO="echo six | nc -u -w 0 ::1 8060; ping -c 1 ::1" hear -i lo ip6 | tidy'
q heard-short bash -c 'DO="ping -c 1 -s 2000 127.0.0.1" hear -i lo -s 60 icmp | tidy'
q heard-refused bash -c 'DO="echo x | nc -u -w 0 127.0.0.1 8099; nc -z 127.0.0.1 8099" hear -i lo port 8099 | tidy'
q heard-in bash -c 'DO="ping -c 2 -i 0.2 127.0.0.1" hear -i lo -Q in icmp | tidy'
q heard-out bash -c 'DO="ping -c 2 -i 0.2 127.0.0.1" hear -i lo -Q out icmp | tidy'
q heard-count bash -c 'tcpdump -Z root -n -t -i lo -c 2 --count icmp 2>/dev/null & sleep 0.7; ping -c 2 -i 0.2 127.0.0.1 > /dev/null; wait'
q heard-many bash -c 'DO="ping -q -f -c 2000 127.0.0.1" hear -i lo icmp | tail -3'
q heard-many-any bash -c 'DO="ping -q -f -c 2000 127.0.0.1" hear -i any icmp | tail -3'
q heard-file bash -c 'DO="$tcp1" hear -i lo -U -w cap.pcap tcp port 8050; tcpdump -n -t -S -r cap.pcap 2>/dev/null | tidy | cut -c1-60; file=$(stat -c %s cap.pcap); echo $((file > 700))'
q heard-file-many bash -c 'DO="for i in 1 2 3; do echo \$i | nc -u -w 0 127.0.0.1 8041; done" hear -i lo -w cap2.pcap udp port 8041; tcpdump -n -t -r cap2.pcap 2>/dev/null | tidy'
q heard-expr bash -c 'DO="$tcp1" hear -i lo -S "tcp[tcpflags] & (tcp-syn|tcp-fin) != 0 and port 8050" | tidy'
q heard-expr-len bash -c 'DO="ping -c 1 -s 10 127.0.0.1; ping -c 1 -s 900 127.0.0.1" hear -i lo "icmp and greater 500" | tidy'
q heard-expr-not bash -c 'DO="ping -c 1 127.0.0.1; $udp3" hear -i lo "not icmp and not tcp" | tidy'
q heard-times bash -c 'timeout 3 tcpdump -Z root -n -i lo -c 1 -tttt icmp 2>/dev/null > tim & sleep 0.7; a=$(date +%s); ping -c 1 127.0.0.1 > /dev/null; wait; b=$(date -d "$(cut -d. -f1 tim)" +%s); echo $((b-a >= 0 && b-a < 3))'
q heard-nano bash -c 'timeout 3 tcpdump -Z root -n -i lo -c 1 --nano icmp 2>/dev/null > tim & sleep 0.7; ping -c 1 127.0.0.1 > /dev/null; wait; cut -d" " -f1 tim | grep -c "\.[0-9]\{9\}$"'
q heard-immediate bash -c 'timeout 3 tcpdump --immediate-mode -Z root -n -t -l -i lo -c 1 icmp 2>/dev/null | tidy & sleep 0.7; ping -c 1 127.0.0.1 > /dev/null; wait'
q heard-ada setpriv --reuid 1000 --regid 1000 --clear-groups tcpdump -n -i lo -c 1
q heard-ada-right setpriv --reuid 1000 --regid 1000 --clear-groups --inh-caps +net_raw --ambient-caps +net_raw bash -c 'timeout 3 tcpdump -n -t -l -i lo -c 1 icmp 2>/dev/null | tidy & sleep 0.7; ping -c 1 127.0.0.1 > /dev/null; wait'
q heard-links tcpdump -i lo -L
q heard-stamps tcpdump -i lo -J
q heard-code tcpdump -i lo -d udp port 53
q heard-none tcpdump -i eth7 -c 1
q ss-packet bash -c '(timeout 2 tcpdump -Z root -n -i lo udp port 9 > /dev/null 2>&1) & sleep 0.8; ss -H0an | tr -s " " | sed "s/ *$//"; ss -H0anpe | grep -o "users:((\"[a-z]*\"" ; ss -H0anb | tail -n +2 | head -4; wait'
q nmap-syn bash -c 'nmap -n -Pn -sS -p 8038-8042,8050 127.0.0.1 | grep "/tcp"'
q nmap-ack bash -c 'nmap -n -Pn -sA -p 8040,8049 127.0.0.1 | grep "tcp"'
q nmap-fin bash -c 'nmap -n -Pn -sF -p 8040,8049 127.0.0.1 | grep "tcp"'
q nmap-udp bash -c 'nmap -n -Pn -sU -p 8041,8042 127.0.0.1 | grep "udp"'
q nmap-protocols bash -c 'nmap -n -Pn -sO -p 1,6,17,99 127.0.0.1 | grep "^[0-9]"'
q nmap-ping bash -c 'nmap -n -sn 127.0.0.1 | grep "Host\|done" | sed "s/(.*latency)//; s/in .*//"'
q nmap-six bash -c 'nmap -n -6 -Pn -sS -p 8059-8060 ::1 | grep "/tcp"'
q nping bash -c 'nping --icmp -c 2 --delay 200ms 127.0.0.1 | grep "Raw packets"'
q nping-tcp bash -c 'nping --tcp -p 8040 -c 2 --delay 200ms 127.0.0.1 | grep "Raw packets\|SA"  | sed "s/.*SA.*/SA/"'
q nping-udp bash -c 'nping --udp -p 8041 -c 2 --delay 200ms 127.0.0.1 | grep "Raw packets"'
q arping-lo arping -c 1 -w 1 -I lo 127.0.0.1
q tcptraceroute bash -c 'tcptraceroute -n 127.0.0.1 8040 2>&1 | sed "s/  .*//"'
q proc-packet bash -c 'cat /proc/net/packet'
down; }
wire() { cd /tmp; [ -d /mods ] && { busybox insmod /mods/e1000.ko; busybox insmod /mods/af_packet_diag.ko; busybox ip link set eth0 up; busybox ip addr add 10.0.2.15/24 dev eth0; busybox ip route add default via 10.0.2.2; }
for ((i=0;i<100;i++)); do ip -4 -o addr show dev eth0 | grep -q 10.0.2.15 && break; sleep 0.1; done; sleep 3
hear() { tcpdump -Z root -n -t -l "$@" > heard 2> heard.err & local p=$! i; for i in $(seq 50); do grep -q "listening on" heard.err 2>/dev/null && break; sleep 0.1; done; sleep 0.2; eval "$DO" > /dev/null 2>&1; sleep 1.2; kill -INT $p 2>/dev/null; wait $p; cat heard; grep "packets" heard.err; }
tidy() { sed 's/10.0.2.15\.[3-6][0-9]\{4\}/10.0.2.15.P/g; s/seq [0-9]\{6,\}/seq S/; s/ack [0-9]\{6,\}/ack A/; s/ id [0-9]*, / id N, /; s/ xid 0x[0-9a-f]*/ xid X/; s/, secs [0-9]*//; s/[0-9.]*ms/T ms/'; }
export -f hear tidy
q ethtool ethtool eth0
q ethtool-i bash -c 'ethtool -i eth0 | grep -v "^version"'
q ethtool-P ethtool -P eth0
q ethtool-T ethtool -T eth0
q ethtool-k bash -c 'ethtool -k eth0 | grep -v "^	" | head -9'
q ethtool-S bash -c 'ethtool -S eth0 | head -1'
q ethtool-lo ethtool lo
q ethtool-none ethtool eth7
q ethtool-set ethtool -s eth0 speed 100 duplex full autoneg off
q class-net bash -c 'ls /sys/class/net; for f in address speed duplex operstate carrier mtu flags type device/vendor device/device; do echo "$f: $(cat /sys/class/net/eth0/$f)"; done'
q class-count bash -c 'a=$(cat /sys/class/net/eth0/statistics/tx_packets); ping -c 3 -i 0.2 10.0.2.2 > /dev/null; b=$(cat /sys/class/net/eth0/statistics/tx_packets); echo $((b-a >= 3 && b-a < 9))'
q arping bash -c 'arping -c 2 -I eth0 10.0.2.2 | tidy'
q arping-nobody arping -c 1 -w 1 -I eth0 10.0.2.77
q arping-same arping -D -c 1 -w 1 -I eth0 10.0.2.77
q arping-taken bash -c 'arping -D -c 1 -w 2 -I eth0 10.0.2.2 | tidy'
q arping-say arping -U -c 1 -w 1 -I eth0 10.0.2.15
q dhclient bash -c 'cp /etc/services /tmp/s 2>/dev/null; timeout 12 dhclient -1 -v -d -cf /dev/null -lf /tmp/leases -pf /tmp/dh.pid -sf /usr/bin/true eth0 2>&1 | grep -v "^Internet\|^Copyright\|^All rights\|^For info" | sed "s/xid.*(/xid (/; s/interval [0-9]*/interval N/; s/renewal in [0-9]*/renewal in N/"; grep -v "renew\|rebind\|expire" /tmp/leases'
q heard-dhcp bash -c 'rm -f /tmp/leases; DO="timeout 5 dhclient -1 -cf /dev/null -lf /tmp/leases -pf /tmp/dh.pid -sf /usr/bin/true eth0" hear -i eth0 -e port 67 or port 68 | tidy | sort -u'
kill $(cat /tmp/dh.pid) 2>/dev/null
q heard-ping bash -c 'DO="ping -c 2 -i 0.2 10.0.2.2" hear -i eth0 -e icmp | tidy'
q heard-arp bash -c 'DO="arping -c 2 -I eth0 10.0.2.2" hear -i eth0 -e arp | tidy | sort | uniq | grep -v "tell 10.0.2.2,"'
q heard-any bash -c 'DO="ping -c 1 10.0.2.2; ping -c 1 127.0.0.1" hear -i any -e icmp | tidy'
q heard-quiet bash -c 'DO="ping -c 1 10.0.2.2" hear -i eth0 -p icmp | tidy'
q promiscuous bash -c '(timeout 3 tcpdump -Z root -n -i eth0 udp port 9 > /dev/null 2>&1) & sleep 1; ip -d link show dev eth0 | grep -o "promiscuity [0-9]*"; wait; ip -d link show dev eth0 | grep -o "promiscuity [0-9]*"'
q ss-packet bash -c '(timeout 2 tcpdump -Z root -n -i eth0 udp port 9 > /dev/null 2>&1) & sleep 0.8; ss -H0an | tr -s " " | sed "s/ *$//"; wait'
q nmap-arp bash -c 'nmap -n -sn 10.0.2.1-4 | grep "report\|MAC\|done" | sed "s/in .* seconds//"'
q nmap-gate bash -c 'nmap -n -Pn -sS -p 9,8099 10.0.2.2 | grep "/tcp"'
q nmap-iflist bash -c 'nmap --iflist | grep -v "^Starting\|^Nmap" | sed "s/ *$//"'
q nping-arp bash -c 'nping --arp -c 2 --delay 200ms 10.0.2.2 | grep "Raw packets\|RCVD" | sed "s/(.*s)//; s/Lost.*//"'
q trace bash -c 'traceroute -n -m 2 -q 1 10.0.2.2 | tidy | head -2'
}
foreign() { cd /tmp; [ -d /mods ] && { busybox insmod /mods/e1000.ko; busybox ip link set eth0 up; sleep 3; }
count() { timeout 2 tcpdump -Z root -n -t -i eth0 "$@" udp port 9999 2>/dev/null > c; for w in 10.9.0.2 255.255.255.255 239.255.1.2; do n=$(grep -c "> $w\.9999" c); echo "$w $((n > 10))"; done; }
export -f count
q foreign-driver bash -c 'cat /sys/class/net/eth0/device/uevent | head -1'
q foreign-quiet bash -c 'count -p'
q foreign-all bash -c 'count'
q foreign-again bash -c 'count -p'
q foreign-two bash -c '(timeout 4 tcpdump -Z root -n -i eth0 udp port 9 > /dev/null 2>&1) & sleep 0.5; count -p; wait; count -p'
}
diag() { cd /tmp; [ -d /mods ] && for m in inet_diag tcp_diag udp_diag raw_diag unix_diag netlink_diag; do busybox insmod /mods/$m.ko 2>/dev/null; done
b nc -l -k 8040; b nc -l -k -u 8041; up 8040; b socat TCP-LISTEN:8050,reuseaddr,fork EXEC:cat; b socat UNIX-LISTEN:/tmp/d.sock,fork EXEC:cat; b nc -l ::1 8060; up 8050; sleep 0.5
(sleep 8 | nc 127.0.0.1 8050) & (sleep 8 | socat - UNIX-CONNECT:/tmp/d.sock) & (sleep 8 | nc ::1 8060) & sleep 1
num='s/pid=[0-9]*/pid=N/g; s/ino:[0-9]*/ino:N/; s/sk:[0-9a-f]*/sk:N/; s/ cgroup:[^ ]*//; s/^\(127.0.0.1\|\[::1\]\):[3-6][0-9]\{4\}/HERE:P/; s/:[3-6][0-9]\{4\}\b/:P/g; s/ *$//; s/  */ /g; /Failed to find cgroup2/d'
export num
q diag-listen bash -c 'ss -Hltn | sed "$num" | sort'
q diag-listen-all bash -c 'ss -Hltnpe | sed "$num" | sort'
q diag-est bash -c 'ss -Htn state established | sed "$num" | sort'
q diag-port bash -c 'ss -Htn "sport = :8050" | sed "$num" | sort'
q diag-port-or bash -c 'ss -Htan "( sport = :8050 or dport = :8060 )" | sed "$num" | sort'
q diag-not bash -c 'ss -Htan "not ( sport > :1024 and dst 127.0.0.0/8 )" | sed "$num" | sort'
q diag-range bash -c 'ss -Htan "sport >= :8040 and sport <= :8050" | sed "$num" | sort'
q diag-autobound bash -c 'ss -Htan autobound | sed "$num" | sort | uniq -c'
q diag-dst bash -c 'ss -Htan dst "[::1]" | sed "$num" | sort'
q diag-info bash -c 'ss -Htin state established "sport = :8050" | tr " " "\n" | grep "cubic\|wscale\|mss\|cwnd\|^rto" | sort'
q diag-memory bash -c 'ss -Htmn state established "sport = :8050" | grep -o "skmem\|rb[0-9]*" | cut -c1-5'
q diag-options bash -c 'ss -Htone "dport = :8050" | sed "$num" | sort'
q diag-tos bash -c 'ss -Hltn --tos "sport = :8040" | sed "$num" | sort'
q diag-udp bash -c 'ss -Huan "sport = :8041" | sed "$num" | sort'
q diag-udp-e bash -c 'ss -Huanep "sport = :8041" | sed "$num" | sort'
q diag-unix bash -c 'ss -Hxl src /tmp/d.sock | sed "s/  */ /g; s/ [0-9][0-9]* \* 0/ N/"'
q diag-unix-est bash -c 'ss -Hx state connected src /tmp/d.sock | sed "s/  */ /g; s/ [0-9][0-9]*/ N/g"'
q diag-unix-e bash -c 'ss -Hxlpme src /tmp/d.sock | tr -s " \t" "\n" | grep "skmem\|users\|uid\|<-\|--" | sed "$num" | cut -c1-20'
q diag-six bash -c 'ss -Ht6an | sed "$num" | sort'
q diag-four bash -c 'ss -Ht4an | sed "$num" | sort'
q diag-raw bash -c 'ss -Hwan | wc -l'
q diag-netlink bash -c 'ss -H -f netlink | wc -l | sed "s/[1-9][0-9]*/some/"'
q diag-summary bash -c 'ss -s | sed "/^Total/d"'
q diag-kill bash -c 'ss -HtnK "dport = :8050" | sed "$num"; echo; ss -Htn state established | sed "$num" | sort'
q diag-kill-listen bash -c 'ss -HltnK "sport = :8050" | sed "$num"; ss -Hltn | sed "$num" | sort'
q diag-json bash -c 'ss -Htlnp "sport = :8040" | wc -w'
q diag-default bash -c 'ss -Hn | sed "$num" | grep -v "^nl\|^u_\|^p_" | sort'
down; }
caps() { cd /tmp; sets() { tr '\0' ' ' < /proc/$1/cmdline | cut -c1-20; grep "^Uid\|^Gid\|^Groups\|^Cap\|^NoNew" /proc/$1/status; }; export -f sets
q setpriv setpriv --dump
q as-ada setpriv --reuid 1000 --regid 1000 --clear-groups --reset-env ping -c 1 127.0.0.1
q as-ada-raw bash -c 'setpriv --reuid 1000 --regid 1000 --clear-groups --inh-caps +net_raw --ambient-caps +net_raw ping -c 1 127.0.0.1 | grep received | sed "s/, time.*//"'
q as-ada-sets bash -c 'setpriv --reuid 1000 --regid 1000 --clear-groups --inh-caps +net_raw,+net_bind_service --ambient-caps +net_bind_service --bounding-set -sys_admin setpriv --dump'
q as-ada-port bash -c 'echo hi | setpriv --reuid 1000 --regid 1000 --clear-groups --inh-caps +net_bind_service --ambient-caps +net_bind_service timeout 1 nc -l 127.0.0.1 81; echo $?'
q as-ada-port-not setpriv --reuid 1000 --regid 1000 --clear-groups timeout 1 nc -l 127.0.0.1 81
q capsh capsh --print
q capsh-drop capsh --drop=cap_chown,cap_net_raw -- -c 'chown 5 /tmp; ping -c 1 127.0.0.1; id -u'
q capsh-user capsh --keep=1 --uid=1000 --inh=cap_net_raw --addamb=cap_net_raw -- -c 'grep ^Cap /proc/self/status; id -u'
q capsh-secure capsh --secbits=0x2f --print
q getpcaps getpcaps 1
useradd() { grep -q "^$1:" /etc/passwd || echo "$1:x:$2:65534::/:/bin/false" >> /etc/passwd; }; useradd dnsmasq 101; useradd _chrony 102; useradd haproxy 103
b dnsmasq -k -p 53 -C /dev/null --no-resolv --no-hosts --address=/kitchen.test/10.1.2.3 -u dnsmasq --listen-address=127.0.0.1 --bind-interfaces; d=$!
printf 'port 1230\nbindaddress 127.0.0.1\ncmdport 0\nlocal stratum 8\nallow\nuser _chrony\npidfile /tmp/chrony.pid\ndriftfile /tmp/drift\n' > ch.conf; mkdir -p /run/chrony /var/lib/chrony; b chronyd -d -x -f /tmp/ch.conf; e=$!
printf 'global\n  user haproxy\n  chroot /var/empty\ndefaults\n  mode http\n  timeout connect 5s\n  timeout client 5s\n  timeout server 5s\nlisten a\n  bind 127.0.0.1:80\n  server s1 127.0.0.1:8001\n' > hap.conf; b haproxy -f /tmp/hap.conf -db; h=$!
files; b python3 -m http.server 8001 --bind 127.0.0.1; up 8001; up 80; sleep 2
q dnsmasq dig +short @127.0.0.1 kitchen.test
q dnsmasq-sets bash -c "sets $d"
q chronyd-sets bash -c "sets $e"
q haproxy-sets bash -c "sets $h"
q haproxy curl -s http://127.0.0.1/w/a.txt
for i in /tmp/log.*; do sed "s#^#real log ${i%.*}: #" $i | grep -v HTTP | head -5; done
down; }
cat > /tmp/li.conf <<X
server.upload-dirs = ( "/tmp" )
server.document-root = "/tmp/w"
server.port = 8003
server.bind = "127.0.0.1"
mimetype.assign = ( ".txt" => "text/plain" )
X
cat > /tmp/ha.conf <<X
global
  maxconn 200
defaults
  mode http
  timeout connect 5s
  timeout client 5s
  timeout server 5s
listen a
  bind 127.0.0.1:8004
  server s1 127.0.0.1:8001 check
  server s2 127.0.0.1:8003 check
X
printf 'Port 8005\nListen 127.0.0.1\nTimeout 10\nMaxClients 20\n' > /tmp/ti.conf
printf 'foreground = yes\npid =\n[w]\naccept = 127.0.0.1:8444\nconnect = 127.0.0.1:8001\ncert = /tmp/kc.pem\n' > /tmp/st.conf
fix() { fixes '*'; }; fix1() { fixes '[u][a-c]*'; }; fix5() { fixes '[u][d-f]*'; }; fix6() { fixes '[u][t-z]*'; }; fix2() { fixes '[u][g-m]*'; }; fix3() { fixes '[u][n-r]*'; }; fix4() { fixes '[u][s-z]*'; }
same() { cd /tmp; for f in $*; do echo "real == $f"; timeout 40 /fix/$f 2>&1; echo "real =="; done; }
bbr() { cd /tmp; [ -d /mods ] && for m in inet_diag tcp_diag tcp_bbr; do busybox insmod /mods/$m.ko 2>/dev/null; done; files
q bbr-there cat /proc/sys/net/ipv4/tcp_available_congestion_control
q bbr-set bash -c 'echo bbr > /proc/sys/net/ipv4/tcp_congestion_control; cat /proc/sys/net/ipv4/tcp_congestion_control'
q bbr-none bash -c 'echo vegas2 > /proc/sys/net/ipv4/tcp_congestion_control; cat /proc/sys/net/ipv4/tcp_congestion_control'
b python3 -m http.server 8001 --bind 127.0.0.1; up 8001; b nc -l -k 8040; up 8040
q bbr-curl bash /usr/bin/sumof curl -s http://127.0.0.1:8001/big.txt
q bbr-ss bash -c '(cat /tmp/w/big.txt /tmp/w/big.txt; sleep 2) | nc 127.0.0.1 8040 & sleep 1.2; ss -Htin dport = 8040 | tr " " "\n" | sed "s/[0-9.]\+[KMG]\?bps/N/g; s/:[0-9][0-9.,\/ms]*/:N/g; s/^[0-9.]\+[KMG]\?$/N/; s/N%/N/" | grep -v "^$\|^N$"; wait'
q bbr-ss-gains bash -c '(cat /tmp/w/big.txt; sleep 2) | nc 127.0.0.1 8040 & sleep 1.2; ss -Htin dport = 8040 | grep -o "bbr:([^)]*)"; wait'
q bbr-python python3 -c 'import socket as s
l=s.create_server(("127.0.0.1",8070)); print(l.getsockopt(6,13,16))
c=s.create_connection(("127.0.0.1",8070)); a,_=l.accept(); a.setsockopt(6,13,b"cubic"); print(a.getsockopt(6,13,16), c.getsockopt(6,13,16), len(c.getsockopt(6,26,64)), len(a.getsockopt(6,26,64)))'
q bbr-back bash -c 'echo cubic > /proc/sys/net/ipv4/tcp_congestion_control; cat /proc/sys/net/ipv4/tcp_congestion_control'
down; }
cmp5() { same uusers ushares ulimits; }; cmp6() { same userve uproc ulinux; }; cmp1() { same uleave uready ulocal; }; cmp2() { same umsg urights unet uroute; }; cmp3() { same uicmp ugroup upackets ushut uscript; }; cmp4() { same ucalls usignals unotify ufifo uepoll ufds; }
aio() { q asyncio python3 /py.py asyncio; q aio2 timeout 8 python3 /aio.py; }
fixes() { for f in /fix/$1; do timeout ${FT:-50} $f > /dev/null 2>&1; echo "real fix ${f##*/} $?"; done; }
change() { cd /tmp; export TERM=dumb
c() { local r; r=$("$@" 2>&1); local e=$?; echo "real \$ $* = $e"; [ -z "$r" ] || echo "$r" | sed 's/^/real   /'; }
t() { sed 's/valid_lft [0-9]*sec preferred_lft [0-9]*sec/valid_lft Nsec preferred_lft Nsec/; s/expires [0-9]*sec/expires Nsec/; s/link\/ether [0-9a-f:]* /link\/ether MAC /; s/fe80::[0-9a-f]\{4\}:[0-9a-f:]*/fe80::X/g; s/^[0-9]*: \(t[a-z0-9]*[:@]\)/N: \1/; s/used [0-9]*\/[0-9]*\/[0-9]*/used N/'; }
s() { echo "real \$ $*"; "$@" 2>&1 | t | sed 's/^/real   /'; }
echo 1 > /proc/sys/net/ipv6/conf/default/disable_ipv6
c ip tuntap add dev ta mode tun
c ip tuntap add dev tb mode tap user 1000
c ip tuntap add dev ta mode tun
s ip tuntap list
( ip monitor all label > /tmp/mon 2>&1 & echo $! > /tmp/mon.pid ); sleep 0.5
s ip link show dev ta
c ip link set dev ta mtu 1400
c ip link set dev ta up
c ip link set dev tb address 02:00:00:00:00:0b
c ip link set dev tb up txqueuelen 500
c ip link set dev tb alias "the second"
c ip addr add 10.9.0.1/24 dev ta
c ip addr add 10.9.0.1/24 dev ta
c ip addr add 10.9.0.2/24 dev ta label ta:two
c ip addr add 10.8.0.1 peer 10.8.0.2 dev tb
c ip addr add 10.7.0.1/16 broadcast + dev tb valid_lft 100 preferred_lft 50
c ip addr add 300.1.1.1/8 dev ta
c ip addr add 10.1.1.1/8 dev nothere
s ip addr show dev ta
s ip addr show dev tb
s ip -br addr
s ip -br link
s ip -o -4 addr
c ip route add 192.168.50.0/24 via 10.9.0.9
c ip route add 192.168.50.0/24 via 10.9.0.9
c ip route replace 192.168.50.0/24 via 10.9.0.8 metric 5
c ip route add 192.168.51.0/24 dev ta src 10.9.0.2 mtu 1200
c ip route add unreachable 192.168.52.0/24
c ip route add blackhole 192.168.53.0/24
c ip route add prohibit 192.168.54.0/24
c ip route add default via 10.9.0.9 dev ta
c ip route add 192.168.55.0/24 via 172.16.0.1
c ip route add 192.168.56.0/24 via 172.16.0.1 dev ta onlink
c ip route append 192.168.51.0/24 dev tb
c ip route change 192.168.51.0/24 dev ta mtu 1300
c ip route add 192.168.60.0/24 dev tb table 100
s ip route
s ip route show table 100
s ip route show table local
s ip route show table all dev ta
s ip route get 192.168.50.7
s ip route get 192.168.51.7
s ip route get 192.168.52.7
s ip route get 192.168.53.7
s ip route get 1.2.3.4
s ip route get 10.9.0.1
s ip route get 192.168.60.1
c ip rule add from 10.7.0.0/16 lookup 100 pref 500
c ip rule add fwmark 0x5 table 100
c ip rule add to 10.200.0.0/16 unreachable
c ip rule add from 10.7.0.0/16 lookup 100 pref 500
s ip rule
s ip route get 192.168.60.1 from 10.7.0.1
s ip route get 192.168.60.1 mark 5
c ip rule del fwmark 0x5 table 100
c ip rule del pref 500
c ip rule del pref 500
s ip rule
c ip route del 192.168.51.0/24
c ip route del 192.168.51.0/24
c ip route del 192.168.51.0/24
c ip route flush table 100
s ip route show table 100
c ip neigh add 10.7.0.5 lladdr 02:00:00:00:00:05 dev tb
c ip neigh add 10.7.0.5 lladdr 02:00:00:00:00:05 dev tb
c ip neigh replace 10.7.0.5 lladdr 02:00:00:00:00:06 dev tb nud permanent
c ip neigh add 10.7.0.6 lladdr 02:00:00:00:00:07 dev tb nud reachable
c ip neigh del 10.7.0.6 dev tb
s ip neigh
c ip neigh flush dev tb
s ip neigh
c ip addr change 10.7.0.1/16 dev tb valid_lft forever preferred_lft forever
c ip addr del 10.9.0.1/24 dev ta
s ip addr show dev ta
s ip route
c ip addr flush dev tb
s ip addr show dev tb
s ip route
c ifconfig ta 10.6.0.1 netmask 255.255.0.0 mtu 1300
s ifconfig ta
c ifconfig ta:1 10.6.1.1 up
s ip -4 addr show dev ta
c ifconfig ta:1 down
c ifconfig tb 10.5.0.1/24 up
c ifconfig tb add 10.5.0.7
c ifconfig tb hw ether 02:00:00:00:00:0c
c ifconfig tb down
c ifconfig tb hw ether 02:00:00:00:00:0c
c ifconfig tb up
s ifconfig tb
c route add -net 192.168.70.0/24 gw 10.6.0.9
c route add -host 192.168.71.1 dev ta
c route add -net 192.168.72.0 netmask 255.255.255.0 reject
c route add default gw 10.6.0.9 metric 7
c route add -net 192.168.70.0/24 gw 10.6.0.9
s route -n
c route del -net 192.168.70.0/24
c route del -net 192.168.70.0/24
c route del default
s route -n
c arp -s 10.5.0.9 02:00:00:00:00:09
c arp -s 10.5.0.10 02:00:00:00:00:0a pub
s arp -n
c arp -d 10.5.0.9
c arp -d 10.5.0.99
s arp -an
c ip link set dev tb down
c ip link set dev tb name tc
s ip -d link show dev tc
s ip -s link show dev tc
c ip link set dev tc up
c ip link set dev tc group 5
s ip link show group 5
c ip link del dev tc
s ip tuntap list
printf 'addr add 10.4.0.1/24 dev ta\nroute add 10.44.0.0/16 via 10.4.0.9\nroute add 10.45.0.0/16 via 1.2.3.4\nroute add 10.46.0.0/16 via 10.4.0.9\n' > /tmp/batch
c ip -force -batch /tmp/batch
s ip route
c ip tuntap del dev ta mode tun
s ip route
sleep 0.5; kill $(cat /tmp/mon.pid)
echo "real == what ip monitor saw"; t < /tmp/mon | sed 's/^/real   /'; }
change6() { cd /tmp; c() { local r; r=$("$@" 2>&1); local e=$?; echo "real \$ $* = $e"; [ -z "$r" ] || echo "$r" | sed 's/^/real   /'; }
t() { sed 's/valid_lft [0-9]*sec preferred_lft [0-9]*sec/valid_lft Nsec preferred_lft Nsec/; s/expires [0-9]*sec/expires Nsec/; s/link\/ether [0-9a-f:]* /link\/ether MAC /; s/fe80::[0-9a-f]\{4\}:[0-9a-f:]*/fe80::X/g; s/^[0-9]*: \(t[a-z0-9]*[:@]\)/N: \1/'; }
s() { echo "real \$ $*"; "$@" 2>&1 | t | sed 's/^/real   /'; }
echo 0 > /proc/sys/net/ipv6/conf/default/disable_ipv6
c ip tuntap add dev ta mode tun
( ip -6 monitor all label > /tmp/mon 2>&1 & echo $! > /tmp/mon.pid ); sleep 0.5
c ip link set dev ta up; sleep 0.3
s ip -6 addr show dev ta
c ip -6 addr flush dev ta
c ip addr add fd09::1/64 dev ta
c ip addr add fd09::1/64 dev ta
c ip addr add fd09::2/64 dev ta preferred_lft 0
c ip addr add fe80::7/64 dev ta
c ip addr add fd08::1 peer fd08::2 dev ta
s ip -6 addr show dev ta
c ip -6 route add fd50::/32 via fd09::9
c ip -6 route add fd50::/32 via fd09::9
c ip -6 route add fd51::/32 via fe80::9 dev ta metric 5
c ip -6 route add fd51::/32 via fe80::9
c ip -6 route replace fd51::/32 dev ta metric 5 mtu 1300
c ip -6 route add unreachable fd52::/32
c ip -6 route add blackhole fd53::/32
c ip -6 route add default via fd09::9
c ip -6 route add fd54::/32 dev ta src fd09::2
s ip -6 route
s ip -6 route show table all
s ip -6 route get fd50::1
s ip -6 route get fd51::1
s ip -6 route get fd52::1
s ip -6 route get fd54::1
s ip -6 route get 2001:db8::1
s ip -6 route get fd09::1
s ip -6 route get fe80::9
s ip -6 route get fe80::9 dev ta
c ip -6 rule add from fd09::/16 lookup 200 pref 77
c ip -6 rule add from fd09::/16 lookup 200 pref 77
c ip -6 route add fd60::/16 dev ta table 200
s ip -6 rule
s ip -6 route get fd60::1 from fd09::1
s ip -6 route get fd60::1
c ip -6 rule del pref 77
c ip -6 route flush table 200
c ip -6 route del fd50::/32
c ip -6 route del fd50::/32
c ip -6 neigh add fd09::5 lladdr 02:00:00:00:00:05 dev ta
s ip -6 neigh
c ip addr del fd09::1/64 dev ta
s ip -6 addr show dev ta
s ip -6 route
s ifconfig ta
c ifconfig ta inet6 add fd07::1/64
c ifconfig ta inet6 del fd07::1/64
c route -A inet6 add fd71::/32 gw fd09::9
c route -A inet6 add fd72::/32 dev ta
c route -A inet6 del fd72::/32 dev ta
s route -n -A inet6
c ip link set dev ta down
s ip -6 addr show dev ta
s ip -6 route
c ip link del dev ta
sleep 0.5; kill $(cat /tmp/mon.pid)
echo "real == what ip monitor saw"; t < /tmp/mon | sed 's/^/real   /'; }
# eth0 as Linux has it at the start: with nothing
fresh() { cd /tmp; [ -d /mods ] && { busybox insmod /mods/e1000.ko 2>/dev/null; busybox mount -o remount,rw /; }; ip link set dev lo up; chmod 755 /usr/sbin/dhclient-script /usr/bin/wg-quick /usr/bin/logger 2>/dev/null
for ((i=0;i<100;i++)); do [ -d /mods ] && break; ip -4 -o addr show dev eth0 | grep -q 10.0.2.15 && break; sleep 0.1; done; ip link set dev eth0 up; sleep 2; }
c() { local r; r=$("$@" 2>&1); local e=$?; echo "real \$ $* = $e"; [ -z "$r" ] || echo "$r" | t | sed 's/^/real   /'; }
t() { sed 's/valid_lft [0-9]*sec preferred_lft [0-9]*sec/valid_lft Nsec preferred_lft Nsec/; s/link\/ether [0-9a-f:]* /link\/ether MAC /; s/fe80::[0-9a-f]\{4\}:[0-9a-f:]*/fe80::X/g; s/^[0-9]*: /N: /; s/time=[0-9.]* ms/time=T/; s/time [0-9]*ms/time T/; s/^rtt.*/rtt/; s/ *$//' | cut -c1-72; }
known() { sed 's/^[0-9-]* [0-9:]* //; s/sid=[0-9a-f ]*/sid=S/; s/peer-id [0-9]*/peer-id N/; s/peer-id: [0-9]*/peer-id: N/; s/\(PID\|Peer\) .*/\1/; s/:[0-9]\{5\}/:P/' | grep -v "library versions\|^OpenVPN 2\|DCO version\|UDPv4 link\|Socket Buffers\|^Restart\|xid"; }
wait_for() { local i; for ((i=0;i<${3:-100};i++)); do grep -q "$2" $1 && return; sleep 0.1; done; echo "real nothing about $2 in $1"; tail -5 $1 | sed 's/^/real   /'; }
lease() { fresh; c ip addr flush dev eth0; c ip route; cp /etc/resolv.conf /tmp/resolv.old 2>/dev/null; rm -f /etc/resolv.conf; mkdir -p /var/lib/dhcp
sed -i 's/^request /request /' /etc/dhcp/dhclient.conf 2>/dev/null
timeout 20 dhclient -1 -v -lf /tmp/leases -pf /tmp/dh.pid -sf /usr/sbin/dhclient-script eth0 2>&1 | sed 's/xid=0x[0-9a-f]*/xid/; s/xid.*(/xid (/; s/interval [0-9]*/interval N/; s/renewal in [0-9]*/renewal in N/' | grep -v "^Internet\|^Copyright\|^All rights\|^For info\|^xid" | cut -c1-72 | sed 's/^/real   /'
c ip -4 addr show dev eth0; c ip route; c cat /etc/resolv.conf; c ping -c 2 -i 0.2 10.0.2.2; c cat /proc/net/route
[ -e /proc/net/status ] && { sed 's/^/omg /' /proc/net/status; sleep 3; c ip -4 addr show dev eth0; }
timeout 20 dhclient -r -v -lf /tmp/leases -pf /tmp/dh.pid -sf /usr/sbin/dhclient-script eth0 2>&1 | grep -v "^Internet\|^Copyright\|^All rights\|^For info\|^Killed\|^Removed" | sed 's/xid=0x[0-9a-f]*/xid/; s/xid.*(/xid (/; s/^/real   /' | cut -c1-78
c ip -4 addr show dev eth0; c ip route; }
lined() { [ -d /mods ] || return; ip addr add 10.0.2.15/24 brd 10.0.2.255 dev eth0; ip route add default via 10.0.2.2; }
over() { c ping -c 3 -i 0.2 $1; c curl -s http://$1:8098/index.html; c bash -c "curl -s http://$1:8098/big | md5sum"; }
ovpn() { fresh; lined; c ip route
for n in u t; do echo "real == $n"; openvpn --config /vpn/$n.conf > /tmp/$n.log 2>&1 & p=$!; wait_for /tmp/$n.log "Initialization Sequence Completed"; sleep 0.5
known < /tmp/$n.log | cut -c1-72 | sed 's/^/real   /'
d=tun0; [ $n = t ] && d=tap0
c ip addr show dev $d scope global; c ip route; c ip route get 10.99.0.1; [ $n = u ] && over 10.77.0.1 || over 10.76.0.1; over 10.99.0.1; timeout 20 iperf3 -c 10.99.0.1 -t 3 -f m | grep "sender\|receiver" | sed "s/^/$n speed /"
timeout 20 iperf3 -c 10.99.0.1 -t 3 -R -f m | grep "sender\|receiver" | sed "s/^/$n back /"
: > /tmp/$n.log; kill -TERM $p; wait $p; echo "real ends with $?"; known < /tmp/$n.log | cut -c1-72 | sed 's/^/real   /'; c ip route; c ip link show dev $d; done; }
wgspeed() { fresh; lined; mkdir -p /var/run/wireguard; export WG_QUICK_USERSPACE_IMPLEMENTATION=wireguard-go; wg-quick up wg0 > /tmp/wg.log 2>&1
for i in 1 2; do for o in "" "-R"; do echo "real $o $(timeout 20 iperf3 -c 10.99.0.1 -t 5 $o -f m | grep "receiver" | tr -s ' ' | cut -d' ' -f5-8)"; done; done
for o in "" "-R"; do echo "real plain $o $(timeout 20 iperf3 -c 10.0.2.2 -t 5 $o -f m | grep "receiver" | tr -s ' ' | cut -d' ' -f5-8)"; done; }
plainr() { fresh; lined; echo "real plain $(timeout 20 iperf3 -c 10.0.2.2 -t 3 -R -f m | tee /tmp/ip.log | grep "receiver" | tr -s ' ' | cut -d' ' -f5-8)"; grep -v "^-\|^$" /tmp/ip.log | sed 's/^/more /'; }
plain3() { fresh; lined; for i in 1 2 3; do timeout 20 iperf3 -c 10.0.2.2 -t 4 -R -P 3 -f m > /tmp/ip.log; echo "real plain3 $(grep "receiver" /tmp/ip.log | tr -s ' ' | cut -d' ' -f5-8 | tr '\n' ' ')"; grep "^.  5\|SUM" /tmp/ip.log | sed 's/^/more /'; done; }
plain() { fresh; lined; for o in "" "-R" "-R -P 3" "-R"; do echo "real plain $o $(timeout 20 iperf3 -c 10.0.2.2 -t 4 $o -f m | tee /tmp/ip.log | grep "receiver" | tr -s ' ' | cut -d' ' -f5-8)"; done; grep -v "^-\|^$" /tmp/ip.log | sed 's/^/more /'; nstat -az 2>/dev/null | grep -i "retr\|prun\|drop\|ooo" | grep -v " 0  " | sed 's/^/more /'; grep -A1 eth0 /proc/net/dev | sed 's/^/more /'; }
wgo() { fresh; lined; mkdir -p /var/run/wireguard; export WG_QUICK_USERSPACE_IMPLEMENTATION=wireguard-go
wg-quick up wg0 > /tmp/wg.log 2>&1; echo "real up = $?"; grep "^\[#\]\|rror" /tmp/wg.log | cut -c1-72 | sed 's/^/real   /'
c ip addr show dev wg0 scope global; c ip route; over 10.78.0.1; over 10.99.0.1
wg show wg0 | sed 's/^/real   /; s/handshake: .*/handshake: T/; s/transfer: .*/transfer: N/; s/port: .*/port: P/'
timeout 20 iperf3 -c 10.99.0.1 -t 3 -f m | grep "sender\|receiver" | sed "s/^/w speed /"; timeout 20 iperf3 -c 10.99.0.1 -t 3 -R -f m | grep "sender\|receiver" | sed "s/^/w back /"
wg-quick down wg0 > /tmp/wg.log 2>&1; echo "real down = $?"; grep "^\[#\]\|rror" /tmp/wg.log | cut -c1-72 | sed 's/^/real   /'; c ip route; c ip link show dev wg0; }
wgup() { fresh; lined; mkdir -p /var/run/wireguard; export WG_QUICK_USERSPACE_IMPLEMENTATION=wireguard-go; wg-quick up wg0 > /tmp/wg.log 2>&1; [ -r /proc/kallsyms ] && [ -n "$KSYM" ] && { echo ksym; cat /proc/kallsyms; }; }
counted() { iperf3 -c $1 -n 1M $2 > /dev/null; echo "real now"; sleep 0.3; iperf3 -c $1 -n 8M $2 -f m | grep receiver | tr -s ' ' | sed 's/^/real x /'; echo "real over"; sleep 1; }
wgcs() { wgup; counted 10.99.0.1; }
wgcr() { wgup; counted 10.99.0.1 -R; }
plcs() { fresh; lined; counted 10.0.2.2; }
plcr() { fresh; lined; counted 10.0.2.2 -R; }
for t in $*; do $t; done
echo real done
