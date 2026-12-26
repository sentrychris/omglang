# nav.sh <questions...>: avahi as mac.local in one network, namesd as omg.local in another, joined by a cable. "@ command" runs beside avahi.
R=/tmp/os/nr; cd /tmp/os/names; /tmp/os/udp2/bin/omg --build tools/names/namesd.omg /tmp/os/namesd > /dev/null || exit 1
printf "card x\nlink up\nstate ok\naddress 10.77.0.2/24\ndns 10.77.0.1\n" > $R/proc/net/status
cd /tmp/os; rm -f $R/run/names/*
ip netns exec nsa timeout 60 bash /tmp/os/avahi/av.sh > /tmp/os/avahi/a.log 2>&1 & A=$!
sleep ${GAP:-2}
ip netns exec nsb timeout 60 ./namesd --root $R > $R/log 2>&1 & B=$!
sleep 3
for q in "$@"; do echo "> $q"; if [ "${q:0:1}" = "@" ]; then ip netns exec nsa ${q:1}; else timeout 10 ip netns exec nsb ./namesd --root $R $q; fi; done 2>&1
kill $B; sleep 0.5; [ -n "$AFTER" ] && ip netns exec nsa $AFTER; kill $A; echo "--- log omg"; cat $R/log;echo "--- log avahi"; grep -v "^Found user\|^avahi-daemon 0\|chroot\|seteuid\|NSS" /tmp/os/avahi/a.log
