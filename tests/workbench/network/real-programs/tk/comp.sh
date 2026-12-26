# only compile the kernel
cd ${W:-/tmp/os/tcpc}; /tmp/os/term/bin/omg tools/os/build_os.omg ${1:-/tmp/os/real/tk/comp} > /tmp/os/real/tk/comp.build 2>&1; tail -${N:-15} /tmp/os/real/tk/comp.build
