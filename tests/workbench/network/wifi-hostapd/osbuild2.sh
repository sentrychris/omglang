# build OMG OS from /tmp/os/wf with the Wi-Fi things on it
cd /tmp/os/wf; O=/tmp/os/wf/bin/omg; B=/tmp/os/wifi
$O --build --raw tools/wifi/raw/tap.omg $B/omg-tap >/dev/null; $O --build --raw tools/usb/raw/talk.omg $B/omg-usb-talk > /dev/null
$O --build $B/bench/chip.omg $B/chip > /dev/null
$O --build tools/wifi/wifi.omg $B/omg-wifi >/dev/null
$O tools/os/build_os.omg --size 64 --add $B/chip=bin/chip --add $B/omg-wifi=bin/omg-wifi --add $B/omg-tap=bin/omg-tap --add $B/omg-usb-talk=bin/omg-usb-talk --add ${SCRIPT:-$B/run/ospsk.sh}=t.sh --add $B/bench/mt7601u.bin=usr/lib/firmware/mt7601u.bin --add $B/rd/bin/busybox=bin/busybox $B/osimg > $B/run/osbuild.txt 2>&1 || tail -5 $B/run/osbuild.txt
grep "Kernel sizes\|files" $B/run/osbuild.txt; ls -la $B/osimg*
