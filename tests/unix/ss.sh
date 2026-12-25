# ss shows the sockets that /proc/net lists. PROC_ROOT is a folder to read in place of
# /proc, here with sockets that are made up. How many blanks there are does not count.

mkdir -p proc/net
export PROC_ROOT="$PWD/proc"
cat > proc/net/tcp << 'END'
  sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
   0: 00000000:0016 00000000:0000 0A 00000000:00000001 00:00000000 00000000     0        0 101 1 0000000000000000 100 0 0 10 0
   1: 0100007F:1F90 00000000:0000 0A 00000000:00000000 00:00000000 00000000  1000        0 102 1 0000000000000000 100 0 0 10 0
   2: 0F02000A:0016 0202000A:C5E8 01 00000024:00000000 01:00000015 00000000     0        0 103 1 0000000000000000 100 0 0 10 0
   3: 0F02000A:D431 08080808:01BB 02 00000001:00000000 01:00000064 00000002  1000        0 104 1 0000000000000000 100 0 0 10 0
   4: 0F02000A:D432 08080808:0050 06 00000000:00000000 03:00000F00 00000000     0        0 0 1 0000000000000000 100 0 0 10 0
   5: 0F02000A:D433 08080808:0050 08 00000000:00000005 00:00000000 00000000  1000        0 106 1 0000000000000000 100 0 0 10 0
END
cat > proc/net/tcp6 << 'END'
  sl  local_address                         remote_address                        st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
   0: 00000000000000000000000000000000:0050 00000000000000000000000000000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 201 1 0000000000000000 100 0 0 10 0
   1: B80D0120000000000000000001000000:9C40 B80D0120000000000000000002000000:01BB 01 00000000:00000000 00:00000000 00000000  1000        0 202 1 0000000000000000 100 0 0 10 0
   2: 0000000000000000FFFF00000F02000A:0050 0000000000000000FFFF00000202000A:C001 01 00000000:00000000 00:00000000 00000000     0        0 203 1 0000000000000000 100 0 0 10 0
END
cat > proc/net/udp << 'END'
   sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode ref pointer drops
    1: 3500007F:0035 00000000:0000 07 00000000:00000000 00:00000000 00000000     0        0 301 2 0000000000000000 0
    2: 0F02000A:0044 0202000A:0043 01 00000000:00000400 00:00000000 00000000     0        0 302 2 0000000000000000 0
END
cat > proc/net/udp6 << 'END'
  sl  local_address                         remote_address                        st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
    1: 00000000000000000000000000000000:14E9 00000000000000000000000000000000:0000 07 00000000:00000000 00:00000000 00000000   102        0 401 2 0000000000000000 0
END
cat > proc/net/raw << 'END'
   sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode ref pointer drops
    1: 00000000:0001 00000000:0000 07 00000000:00000000 00:00000000 00000000     0        0 501 2 0000000000000000 0
END
cat > proc/net/raw6 << 'END'
  sl  local_address                         remote_address                        st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
END
cat > proc/net/unix << 'END'
Num       RefCount Protocol Flags    Type St Inode Path
0000000000000000: 00000002 00000000 00010000 0001 01   601 /run/login/1000
0000000000000000: 00000003 00000000 00000000 0001 03   602 /run/login/1000
0000000000000000: 00000003 00000000 00000000 0001 03   603
0000000000000000: 00000002 00000000 00000000 0002 01   604 @hidden
0000000000000000: 00000002 00000000 00010000 0005 01   605 /run/x
END
t() {
    printf '%s\n' "\$ ss $*"
    ss "$@" | tr -s ' ' | sed 's/PortProcess/Port Process/; s/ $//'
}
t -n
t -an
t -tan
t --tcp --listening --numeric
t -uan
t -xa
t -wan
t -tane
t -tano
t -Htan
t -4 -n
t -4 -tan
t -6 -tan
t -tuln
echo "-- states"
t -tan state established
t -tan state listening
t -tn state connected
t -tn state time-wait
t -tn exclude time-wait
t -n state closed
echo "-- filters"
t -tan sport = :22
t -tan sport :22
t -tan 'dport != :443'
t -tan dport ge 443
t -tan 'dport > :80 and dport < :443'
t -tan dst 8.8.8.8
t -tan dst 8.8.8.8:443
t -tan dst 8.8.8.0/24
t -tan src 127.0.0.0/8
t -tan src '[2001:db8::1]:40000'
t -tan src '[2001:db8::/32]'
t -tan src '[2001:db8::/32]:40000'
t -tan '( sport = :22 or sport = :80 ) and not dst 10.0.2.2'
t -tan 'sport = :22 || dport = :80'
t -tan ! dst 8.8.8.8
t -tan state connected dst 8.8.8.8
echo "-- mistakes"
for bad in "-tan foo" "-tan sport" "-tan state nowhere" "-tan ( sport = :22" "-Z"; do
    ss $bad > said; [ $? != 0 ] && [ ! -s said ]; echo "$bad: $?"
done
