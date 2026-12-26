R=/tmp/os/nr; cd /tmp/os; rm -f $R/run/names/*
printf "card x\nlink up\nstate ok\naddress 10.77.0.2/24\ndns 10.77.0.1\n" > $R/proc/net/status
T=$(head -c 240 /dev/zero | tr '\0' 'x')
ip netns exec nsa timeout 50 dnsmasq -d -C /dev/null --listen-address=10.77.0.1 --bind-interfaces --no-resolv --no-hosts --log-queries --user=root \
  --address=/www.test/192.0.2.1 --address=/www.test/2001:db8::1 --cname=alias.test,www.test --local-ttl=100 $(for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo --txt-record=large.test,$i$T; done) --mx-host=test,mail.test,10 --local=/test/ > dnsmasq.log 2>&1 & A=$!
sleep 0.5
ip netns exec nsb timeout 50 ./namesd --root $R > $R/log 2>&1 & B=$!
sleep 2
D="ip netns exec nsb /tmp/os/avahi/dig.sh @127.0.0.53 +time=5 +tries=1"
for q in "+short www.test" "+short AAAA www.test" "+short alias.test" "+noall +comments nothing.test" "+noall +comments MX test" "+short +tcp www.test" "+ignore +noall +comments TXT large.test" "+noall +comments TXT large.test" "+noedns +noall +comments WWW.test" "+noedns +ignore +noall +comments TXT large.test" "+bufsize=4096 +noall +comments +ignore TXT large.test" "+dnssec +noall +comments www.test" "+edns=1 +noednsneg +noall +comments www.test" "+opcode=2 +noall +comments www.test" "CH TXT version.bind +noall +comments" "+noall +comments AXFR test" "+short +noall +answer -x 127.0.0.1" "+tcp +keepopen +short www.test alias.test localhost"; do echo "> $q"; $D $q 2>&1 | grep -v "^$\|Got answer\|global options" | cut -c1-120 | head -8; done
ip netns exec nsb ./namesd --root $R find large.test txt | cut -c1-30 | sort | uniq -c | head -3
ip netns exec nsb unshare -m bash -c 'echo nameserver 127.0.0.53 > /tmp/os/resolv; mount --bind /tmp/os/resolv /etc/resolv.conf; time getent ahosts www.test; getent hosts omg.local; getent ahostsv4 localhost; time getent ahosts nobody.local; time python3 -I -c "import socket; print(socket.gethostbyname(\"www.test\"))"; cat > /tmp/os/t4.omg <<X
;;;omg
emit dns_lookup("www.test")
X
/tmp/os/udp2/bin/omg /tmp/os/t4.omg' 2>&1 | grep -v "^$\|user\|sys"
grep -c "query\[" dnsmasq.log; kill $B $A; cat $R/log
