#!/bin/bash
# Makes the disks in tests/foreign/disks with the real Linux and ntfs-3g, and writes down what
# those say is on them. Only by hand, as root on Linux, with e2fsprogs, ntfs-3g and attr:
#
#   tests/foreign/make.sh [NAME...]
#
# The files in it are easy to pack: numbers and zeros. Every run makes other disks (times,
# identifiers), so there is no need for one unless something has to be added.

set -eu
cd "$(dirname "$0")"
here=$PWD
[ "$(id -u)" = 0 ] || { echo "only for root" >&2; exit 1; }
W=$(mktemp -d)
D=$W/disk
mkdir "$D"
trap 'umount "$D" 2> /dev/null || :; rm -rf "$W"' EXIT
../../bin/omg --build foreign_test.omg "$W/foreign_test" > /dev/null

# What every disk has. Holes, a file in many pieces, names of every kind, and enough of them
# for a directory with a tree.
fill() {
    mkdir -p a/b/c "with space" many
    echo hello > a/hello.txt
    seq 6000 > a/numbers
    ln a/numbers a/b/linked
    printf tiny > tiny
    seq 50 > a/short
    : > empty
    truncate -s 3M sparse
    printf middle | dd of=sparse bs=1 seek=1234567 conv=notrunc status=none
    truncate -s 5G far
    printf end | dd of=far bs=1 seek=5368709000 conv=notrunc status=none
    for i in $(seq 1 "$1"); do echo "$i" > "many/file number $i"; done
    rm -f many/*7
    for i in $(seq 40); do
        yes "piece $i" | head -c 4096 | dd of=pieces bs=4k count=1 seek=$((i * 3)) iflag=fullblock conv=notrunc status=none
        yes "$i" | head -c 1700 >> pieces2
    done
    printf x > 'größe 漢字 😀'
    touch -d '2100-01-02 03:04:05.123' a/short
    touch -d '1960-01-01' tiny
}
fill_linux() {
    ln -s a/hello.txt short
    ln -s "$(printf 'long%.0s' $(seq 50))" long
    mkfifo pipe
    mknod dev c 1 3
    chown 1000:70000 a/hello.txt
    chmod 640 a/hello.txt
    # What was reserved and never written is zeros.
    fallocate -l 300K reserved 2> /dev/null || :
    printf begin | dd of=reserved conv=notrunc status=none
}
# finished NAME: the image is ready. What is on it says a fresh look, for reading only.
# ntfs-3g lets everybody write, and puts its own directory in front of absolute links.
finished() {
    "$W/foreign_test" tree "$D" > "$W/list"
    if [ "$(stat -f -c %T "$D")" = fuseblk ]; then
        sed -i "s/ dir 511 / dir 365 /; s/ file 511 / file 292 /; s| $D/| /|" "$W/list"
    fi
    cp "$W/list" "$here/disks/$1.txt"
    umount "$D"
    gzip -9 -n < "$W/$1.img" > "$here/disks/$1.img.gz"
    ls -l "$here/disks/$1".*
}
# linux NAME SIZE NAMES mkfs.ext4 options
linux() {
    local name=$1 size=$2 names=$3
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.ext4 -q -F -L "Linux files" "$@" "$W/$name.img"
    mount -o loop "$W/$name.img" "$D"
    (cd "$D" && fill "$names" && fill_linux)
    umount "$D"
    mount -o loop,ro "$W/$name.img" "$D"
    finished "$name"
}
# The disk as it is in the middle of its work: what the journal says has to be done first.
# crash NAME SIZE mkfs.ext4 options. The disk got another name just before that, so its first
# block is newer in the journal, too.
crash() {
    local name=$1 size=$2 loop
    shift 2
    truncate -s "$size" "$W/$name.img"
    mkfs.ext4 -q -F -b 1024 -J size=1 "$@" "$W/$name.img"
    loop=$(losetup --find --show "$W/$name.img")
    mount -o commit=1000 "$loop" "$D"
    (cd "$D" && fill 60 && fill_linux && sync -f . && rm -r many/*3 a/b && mkdir a/new)
    e2label "$loop" "New name"
    yes last | head -c 400000 > "$D/a/new/last"
    sync "$D/a/new/last" "$D/a/new"
    cp "$W/$name.img" "$W/now.img"
    umount "$D"
    losetup -d "$loop"
    mv "$W/now.img" "$W/$name.img"
    dumpe2fs -h "$W/$name.img" 2> /dev/null | grep -q needs_recovery || { echo "$name: nothing is in the journal" >&2; exit 1; }
    cp "$W/$name.img" "$W/repaired.img"
    mount -o loop "$W/repaired.img" "$D"
    finished "$name"
}
# windows NAME SIZE NAMES mkfs.ntfs options
windows() {
    local name=$1 size=$2 names=$3
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.ntfs -q -F -L "Windows Daten" "$@" "$W/$name.img" > /dev/null 2>&1
    ntfs-3g "$W/$name.img" "$D"
    (
        cd "$D"
        fill "$names"
        mkdir packed
        setfattr -h -v 0x00000800 -n system.ntfs_attrib_be packed
        seq 15000 > packed/numbers
        { head -c 200000 /dev/zero; seq 3000; head -c 70000 /dev/zero; head -c 9000 /dev/urandom; } > packed/mixed
        echo small > packed/small
        python3 "$here/links.py"
        ln -s "a/größe 漢字" oldlink
        [ "$name" != asleep ] || { printf hibr; head -c 9000 /dev/zero; } > hiberfil.sys
    )
    umount "$D"
    ntfs-3g -o ro "$W/$name.img" "$D"
    finished "$name"
}

mkdir -p disks
for name in ${*:-ext4 inline ext2 crash clusters ntfs asleep}; do
    case $name in
        ext4) linux ext4 12M 400 -b 4096 -J size=4 ;;
        inline) linux inline 6M 150 -b 1024 -I 256 -O ^metadata_csum,^has_journal,inline_data,meta_bg,^resize_inode ;;
        ext2) linux ext2 6M 150 -b 1024 -I 128 -O none ;;
        crash) crash crash 5M -O ^metadata_csum ;;
        clusters) crash clusters 6M -O bigalloc -C 4096 ;;
        ntfs) windows ntfs 12M 300 -c 4096 ;;
        asleep) windows asleep 6M 60 -c 512 ;;
    esac
done
