# mk.sh: ways.omg for both systems, and the kernel of $W
cd /tmp/os/wan; { cat /tmp/os/tcpc/tests/fixtures/os/rawlib.omg; tail -n +2 ways.omg; } > ways_all.omg; /tmp/os/term/bin/omg --build --raw ways_all.omg ways > /dev/null
cp ways lrw/t/; (cd lrw && find . | cpio -o -H newc 2>/dev/null | gzip -1 > ../lrw.gz)
cd ${W:-/tmp/os/tcpc}; /tmp/os/term/bin/omg tools/os/build_os.omg --add /tmp/os/wan/ways=bin/urate /tmp/os/wan/${1:-im_bbr} > /tmp/os/wan/bbr.build 2>&1 || tail -5 /tmp/os/wan/bbr.build
