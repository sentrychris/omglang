# mkb.sh SRC NAME: one program for OMG OS only
cd /tmp/os/wan; { cat /tmp/os/tcpc/tests/fixtures/os/rawlib.omg; tail -n +2 $1.omg; } > $1_all.omg; /tmp/os/term/bin/omg --build --raw $1_all.omg $1 > /dev/null
cd ${W:-/tmp/os/tcpc}; /tmp/os/term/bin/omg tools/os/build_os.omg --add /tmp/os/wan/$1=bin/urate /tmp/os/wan/$2 > /tmp/os/wan/bbr.build 2>&1 || tail -5 /tmp/os/wan/bbr.build
