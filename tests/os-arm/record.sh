#!/bin/bash
# tests/os-arm/record.sh LINUX-BUILD [PROGRAM...]
#
# What the programs of tests/os-arm that look at ARM's registers say on Linux for ARM,
# to PROGRAM.expected. LINUX-BUILD is where Linux was built for that, from its own source:
#
#   m="make ARCH=arm64 LLVM=1 O=/tmp/linux-arm"
#   $m tinyconfig; cat .../tests/os-arm/linux.config >> /tmp/linux-arm/.config
#   $m olddefconfig; $m Image
#
# The recorded ones are from Linux 7.3.5, in QEMU 8.2.

set -eu
cd "$(dirname "$0")"
linux=$(cd "$1" && pwd)
shift
[ $# -gt 0 ] || set -- trace filters cores
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cc="aarch64-linux-gnu-gcc -Wall -O2 -static"
$cc -o "$w/mount" mount.c
$cc -o "$w/run" run.c
{
    echo 'dir /dev 0755 0 0'
    echo 'nod /dev/console 0600 0 0 c 5 1'
    echo "file /init $w/mount 0755 0 0"
    echo "file /run $w/run 0755 0 0"
    echo 'dir /t 0755 0 0'
    for p in "$@"; do
        $cc -o "$w/$p" "$p.c" -lpthread
        echo "file /t/$p $w/$p 0755 0 0"
    done
} > "$w/list"
"$linux/usr/gen_init_cpio" "$w/list" > "$w/files.cpio"
: > "$w/log"
qemu-system-aarch64 -M virt -cpu cortex-a53 -m 512 -smp 2 -display none -no-reboot -serial "file:$w/log" \
    -kernel "$linux/arch/arm64/boot/Image" -initrd "$w/files.cpio" \
    -append "console=ttyAMA0 quiet" &
pid=$!
for _ in $(seq 240); do
    ! grep -q '^=== all done' "$w/log" || break
    sleep 0.5
done
kill $pid
wait $pid || true
for p in "$@"; do
    tr -d '\r' < "$w/log" | sed -n "/^=== $p\$/,/^=== $p ended/p" |
        sed "/^=== $p\$/d; /^\[ *[0-9]*\.[0-9]*\]/d; s/^=== $p ended with 0\$/ended/" > "$w/$p.new"
    [ "$(tail -n 1 "$w/$p.new")" = ended ] || { echo "$p did not get to its end" >&2; exit 1; }
    cp "$w/$p.new" "$p.expected"
done
