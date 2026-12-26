# bochs run: run.sh IMAGE SECONDS LASTLINE [CPU] [N] [MB]
D=/tmp/os/bx/r$$_$RANDOM; mkdir -p $D; cp "$1" $D/d.img; S=$(stat -c %s "$1"); C=$((S/516096)); [ $((C*516096)) -lt $S ] && C=$((C+1)); truncate -s $((C*516096)) $D/d.img
python3 -c "import sys; b=bytearray(128); b[0x5F]=${5:-1}-1; n=(${6:-256}-16)*16; b[0x34]=n&255; b[0x35]=n>>8; b[0x31]=b[0x18]=0xFC; sys.stdout.buffer.write(b)" > $D/cmos
cat > $D/rc <<R
megs: ${6:-256}
cpu: model=${4:-broadwell_ult}, count=${5:-1}, ips=${IPS:-60000000}, reset_on_triple_fault=0
romimage: file=/usr/share/seabios/bios.bin
vgaromimage: file=/usr/share/seabios/vgabios-stdvga.bin
display_library: x
vga: extension=vbe, update_freq=1
ata0-master: type=disk, path=$D/d.img, mode=flat, cylinders=$C, heads=16, spt=63
pci: enabled=1, chipset=i440fx, slot1=pcivga
boot: disk
cmosimage: file=$D/cmos, rtc_init=time0
com1: enabled=1, mode=file, dev=$D/com1
clock: sync=none, time0=utc
log: $D/log
panic: action=report
error: action=report
info: action=report
debug: action=ignore


R
cd $D; echo c > dbg; (DISPLAY=:77 ${BX:-bochs-bin} -q -f rc -rc dbg > out 2>&1 < /dev/null) & B=$!
i=0; loop=1; while [ $i -lt $(($2*2)) ]; do sleep 0.5; i=$((i+1)); grep -aq "$3" com1 2>/dev/null && break; kill -0 $B 2>/dev/null || break; done
echo "after $((i/2)) s"; kill $B 2>/dev/null; wait $B 2>/dev/null; tr -d "\r" < com1 | grep -av "^.SELFTEST. \(ok\|skip\|omgfs\|SB\|PIT\|OMG\|E820\|CPU\|PCI\)"; cd /; tail -1 $D/out >&2; rm -r $D
