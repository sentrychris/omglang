# nmb.sh: kernel of /tmp/os/names, namesd, two disks
cd /tmp/os/names; N=/tmp/os/udp2/bin/omg; D=/tmp/os/nmd
$N --build tools/names/namesd.omg $D/namesd > /dev/null || exit 1
$N --build tools/os/build_os.omg $D/build_os > /dev/null || exit 1
$N --build tools/unix/firewall.omg $D/fwc > /dev/null
for h in one two; do echo $h > $D/$h.name; cp $D/build_os tools/os/.bn$h; tools/os/.bn$h --add $D/namesd=bin/namesd --add $D/$h.name=etc/hostname --add $D/fwc=bin/firewall --add tools/desktop/usr/lib/firewall=usr/lib/firewall $D/$h > $D/$h.out 2>&1; grep -h "Complete\|rror" $D/$h.out; rm -f tools/os/.bn$h; done
