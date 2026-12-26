# ci.sh WORKTREE PROGRAM...: raw fixtures as the user of a CI machine on Ubuntu's kernel, beside what root gets here
D=/tmp/os/asci; W=$1; shift; r=$D/r; rm -rf $r $D/o; mkdir -p $r/{bin,lib/x86_64-linux-gnu,lib64,tmp,proc,sys,dev} $D/o
for n in "$@"; do ( { cat $W/tests/fixtures/os/rawlib.omg; tail -n +2 $W/tests/fixtures/os/$n.omg; } > $D/o/$n.omg; $W/bin/omg --build --raw $D/o/$n.omg $r/bin/$n | grep -v ^built; mkdir $D/o/$n.d; cd $D/o/$n.d; timeout 60 $r/bin/$n > $D/o/$n.root 2>&1 ) & done; wait
cp $D/cimany /tmp/os/sng/px/init $r/bin/; cp /tmp/os/sng/px/init $r/init; echo "/bin/cimany $*" > $r/cmd
cp /lib/x86_64-linux-gnu/libc.so.6 $r/lib/x86_64-linux-gnu/; cp /lib64/ld-linux-x86-64.so.2 $r/lib64/
rm -f $D/lin.img; mke2fs -q -t ext4 -d $r $D/lin.img 40M
timeout ${T:-400} qemu-system-x86_64 -cpu max -smp 4 -m 1G -display none -monitor none -no-reboot -serial file:$D/vmlog -drive format=raw,file=$D/lin.img -snapshot -kernel /tmp/os/lnx/w/vmlinuz -append "root=/dev/sda rw console=ttyS0 quiet init=/init" < /dev/null
tr -d '\r' < $D/vmlog | awk -v d=$D/o '/^== /{f=d"/"$2".user"; s=$3; print $2, s > "/dev/stderr"; next} f{print > f}'
for n in "$@"; do diff $D/o/$n.root $D/o/$n.user > $D/o/$n.diff && echo "$n same" || { echo "$n: $(grep -c '^[<>]' $D/o/$n.diff)"; head -${H:-12} $D/o/$n.diff; }; done
