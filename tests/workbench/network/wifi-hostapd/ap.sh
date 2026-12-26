# ap.sh PORT SECONDS NAME [extra lines for hostapd.conf]: a real Linux as access point; its log is NAME.log here
P=$1 S=$2 N=$3 X="$4"; D=/tmp/os/wifi/run; mkdir -p $D
W=$(mktemp -d $D/ap.XXXX); cp -r /tmp/os/wifi/rd $W/rd
python3 -I - "$W/rd/t/run.sh" "$P" "$S" "${SSID:-omgnet}" "${CHAN:-6}" "$X" "${DBG:-}" "${THEN:-:}" <<'P'
import sys
t=open('/tmp/os/wifi/bench/ap.sh.in').read(); out,p,s,ssid,ch,x,d,th=sys.argv[1:]
for a,b in (('@PORT@',p),('@SECS@',s),('@SSID@',ssid),('@CHAN@',ch),('@EXTRA@',x),('@D@',d),('@THEN@',th)): t=t.replace(a,b)
open(out,'w').write(t)
P
(cd $W/rd && find . | cpio -o -H newc 2>/dev/null | gzip -1 > ../rd.gz); rm -rf $W/rd
timeout $((S+30)) qemu-system-x86_64 -m 384M -display none -no-reboot -kernel /tmp/os/linux/x/boot/vmlinuz-* -initrd $W/rd.gz -append "console=ttyS0 quiet loglevel=4 panic=-1" -serial file:$D/$N.log -nic user,model=e1000 > $W/qemu.out 2>&1
rm -rf $W
