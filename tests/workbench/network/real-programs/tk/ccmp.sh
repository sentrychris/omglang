# ccmp.sh PART... : parts of real.sh on Linux and OMG OS (no network card), the first 80 columns compared
cd /tmp/os/tun/r; P=$(echo $* | tr ' ' ,)
(T=${T:-60} bash /tmp/os/real/lin.sh /tmp/os/tun/r/l.log $P > l.out & IMG=${IMG:-chg} T=${T:-60} X="-nic none" bash /tmp/os/real/omg.sh /tmp/os/tun/r/o.log $P > o.out & wait)
bash /tmp/os/tun/ccut.sh l.out > l.cut; bash /tmp/os/tun/ccut.sh o.out > o.cut
diff l.cut o.cut > d.out; echo "Linux $(wc -l < l.cut), OMG OS $(wc -l < o.cut), differ $(grep -c '^[<>]' d.out)"
