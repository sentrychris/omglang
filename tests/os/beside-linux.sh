#!/bin/bash
# beside-linux.sh [-u] [-c CORES] KERNEL FIXTURE...
#
# Runs programs of tests/fixtures/os (their names, without .omg) as root in two machines, one
# with a Linux and one with OMG OS, and shows where they print something else. That is how
# the kernel is compared with Linux where root is needed, which a container has only in part.
#
# KERNEL is a Linux kernel with ext4 and the driver of QEMU's disks in it, such as Ubuntu's
# /boot/vmlinuz. 6.8 is what OMG OS is compared with. With -u the programs run as user 1001
# with the settings of CI's machines (Ubuntu 26.04), where some print less.
#
# What Linux says of a fixture that needs root is kept beside it as NAME.expected. Linux itself
# varies in some lines: run it twice before saying that the kernel is wrong.
#
# Needs cc, mke2fs and qemu-system-x86_64.

set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
user='' cores=2
while getopts uc: o; do
    case $o in
        u) user=user ;;
        c) cores=$OPTARG ;;
        *) exit 2 ;;
    esac
done
shift $((OPTIND - 1))
[ $# -ge 2 ] || { sed -n '2,3p' "${BASH_SOURCE[0]}"; exit 2; }
linux=$1
shift
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cc -O2 -static -o "$w/init" tests/os/linux-init.c || exit 1

# Until the program has ended or nothing has been said for LIMIT seconds. (OMG OS has no call
# that switches the machine off.)
machine() { # LOG QEMU-OPTIONS...
    local log=$1 pid now size=0 quiet=0
    shift
    : > "$log"
    qemu-system-x86_64 -cpu max -smp "$cores" -m 512M -display none -monitor none -no-reboot \
        -serial "file:$log" "$@" < /dev/null 2> /dev/null &
    pid=$!
    while [ $quiet -lt "${LIMIT:-60}" ] && kill -0 $pid 2> /dev/null && ! grep -aq 'ended with [0-9]\|^\[PANIC\]' "$log"; do
        sleep 1
        now=$(wc -c < "$log")
        if [ "$now" = "$size" ]; then quiet=$((quiet + 1)); else quiet=0 size=$now; fi
    done
    sleep 0.5
    kill $pid 2> /dev/null
    wait $pid 2> /dev/null
}

on_linux() {
    mkdir -p "$w/$1.root"/{bin,tmp,proc,sys,dev}
    cp "$w/init" "$w/$1.root/init"
    cp "$w/$1" "$w/$1.root/bin/$1"
    echo "/bin/$1 $user" > "$w/$1.root/cmd"
    mke2fs -q -t ext4 -d "$w/$1.root" "$w/$1.ext4" 30M > /dev/null || return 1
    machine "$w/$1.linux" -drive "format=raw,file=$w/$1.ext4" -kernel "$linux" \
        -append "root=/dev/sda rw console=ttyS0 quiet init=/init"
    tr -d '\r' < "$w/$1.linux" | grep -av '^\[ *[0-9]*\.[0-9]*\] ' > "$w/$1.a"
}

on_omg_os() {
    echo "/bin/$1 $user" > "$w/$1.cmd"
    bin/omg tools/os/build_os.omg --size 32 --add "$w/init=bin/init" --add "$w/$1=bin/$1" \
        --add "$w/$1.cmd=cmd" "$w/$1.os" > "$w/$1.build" 2>&1 || { tail -5 "$w/$1.build"; return 1; }
    machine "$w/$1.omg" -drive "format=raw,file=$w/$1.os.img" -fw_cfg name=opt/omgos/cmdline,string=console=serial
    tr -d '\r' < "$w/$1.omg" | sed -n 's/^\[TERM\] //p' | grep -av '^Stopped: \|^OMG OS .* the console of the kernel$\| MiB of memory$' > "$w/$1.b"
    grep -a '^BUG\|^\[PANIC\]\|^\[FAULT\]' "$w/$1.omg"
}

code=0
for p in "$@"; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$p.omg"; } > "$w/$p.omg"
    bin/omg --build --raw --target linux-x64 "$w/$p.omg" "$w/$p" > "$w/$p.build" || { cat "$w/$p.build"; exit 1; }
    on_linux "$p" &
    on_omg_os "$p"
    wait
    if diff <(sed '/^$/d' "$w/$p.a") <(sed '/^$/d' "$w/$p.b") > "$w/$p.diff"; then
        echo "$p: the same, $(grep -c . "$w/$p.a") lines"
    else
        echo "$p: $(grep -c '^[<>]' "$w/$p.diff") lines are different, < is Linux"
        cat "$w/$p.diff"
        code=1
    fi
done
exit $code
