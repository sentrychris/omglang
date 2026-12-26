# linvm.sh PROGRAM [CORES]: a raw fixture as root on Ubuntu's 6.8 kernel in QEMU; result PROGRAM.vm
D=/tmp/os/ipc; n=$1; cd $D; r=$D/r.$n; rm -rf $r; mkdir -p $r/{bin,lib/x86_64-linux-gnu,lib64,tmp,proc,sys,dev}
cp $D/$n $r/bin/$n; cp /tmp/os/sng/px/init $r/init; echo "/bin/$n" > $r/cmd; cp /bin/sh $r/bin/sh
cp /lib/x86_64-linux-gnu/libc.so.6 $r/lib/x86_64-linux-gnu/; cp /lib64/ld-linux-x86-64.so.2 $r/lib64/
rm -f $n.lin.img; mke2fs -q -t ext4 -d $r $n.lin.img 30M
timeout ${T:-100} qemu-system-x86_64 -cpu max -smp ${2:-2} -m 512M -display none -monitor none -no-reboot -serial file:$n.vmlog -drive format=raw,file=$n.lin.img -snapshot -kernel /tmp/os/lnx/w/vmlinuz -append "root=/dev/sda rw console=ttyS0 quiet init=/init" < /dev/null
tr -d '\r' < $n.vmlog | grep -av "^ended with\|^\[ " > $n.vm; rm -rf $r $n.lin.img; wc -l $n.vm
