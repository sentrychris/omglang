#!/bin/bash
# Makes the disks in tests/foreign/disks with the real Linux, ntfs-3g, exfat-fuse and mtools, and
# writes down what those say is on them. Only by hand, as root on Linux, with e2fsprogs, ntfs-3g,
# attr, dosfstools, mtools, exfatprogs, exfat-fuse, btrfs-progs, xfsprogs and lvm2:
#
#   tests/foreign/make.sh [NAME...]
#
# The files in it are easy to pack: numbers and zeros. Every run makes other disks (times,
# identifiers), so there is no need for one unless something has to be added.
#
# "xfs-old" is of the kind from before 2014. The kernel has to have CONFIG_XFS_SUPPORT_V4 for it, as
# those of Ubuntu and Debian still do.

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
# xfs_disk NAME SIZE NAMES mkfs.xfs options. So small a disk is made for tests only, says mkfs.
xfs_disk() {
    local name=$1 size=$2 names=$3
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.xfs -q -f -L "Linux files" "$@" --unsupported "$W/$name.img" 2> /dev/null
    mount -o loop "$W/$name.img" "$D"
    (cd "$D" && fill "$names" && fill_linux)
    umount "$D"
    mount -o loop,ro "$W/$name.img" "$D"
    finished "$name"
}
# xfs_crash NAME SIZE NAMES mkfs.xfs options: a disk whose last changes are only in its log.
xfs_crash() {
    local name=$1 size=$2 names=$3
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.xfs -q -f -L "Linux files" "$@" --unsupported "$W/$name.img" 2> /dev/null
    mount -o loop "$W/$name.img" "$D"
    (cd "$D" && fill "$names" && fill_linux)
    umount "$D"
    mount -o loop "$W/$name.img" "$D"
    (cd "$D" && rm -r many/*3 a/b && mkdir a/new && mv many a/more && ln -s "$(printf 'far%.0s' $(seq 100))" a/new/link &&
        for i in $(seq 30); do echo "new $i" > "a/new/file $i"; done && sync a/new && truncate -s 100 a/numbers)
    yes last | head -c 400000 > "$D/a/new/last"
    sync "$D/a/new/last"
    xfs_io -x -c "shutdown -f" "$D"
    umount "$D"
    xfs_logprint -t "$W/$name.img" 2> /dev/null | grep -q "<DIRTY>" || { echo "$name: nothing is in the log" >&2; exit 1; }
    cp "$W/$name.img" "$W/repaired.img"
    mount -o loop "$W/repaired.img" "$D"
    finished "$name"
}
# btrfs_disk NAME SIZE NAMES mkfs.btrfs options. As Fedora has it, with what is packed in "home", and
# with another subvolume for Linux to take if nobody says which.
btrfs_disk() {
    local name=$1 size=$2 names=$3
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.btrfs -q -L "Linux files" "$@" "$W/$name.img"
    mount -o loop "$W/$name.img" "$D"
    # Everything twice. mkfs.btrfs can do that only on larger disks.
    [ "$name" = btrfs ] || btrfs -q balance start -f -sconvert=dup -mconvert=dup -dconvert=dup "$D"
    (
        cd "$D"
        for made in root home root/inner; do btrfs -q subvolume create $made; done
        cd root
        fill "$names"
        fill_linux
        mknod large b 259 70000
        echo in > inner/file
        btrfs subvolume set-default .
        cd ../home
        for how in zlib lzo zstd; do
            mkdir $how
            btrfs property set $how compression $how
            (
                cd $how
                seq 15000 > numbers
                seq 150 > small
                { head -c 200000 /dev/zero; seq 3000; head -c 5000 /dev/urandom; } > mixed
                sync -f .
                printf x | dd of=mixed bs=1 seek=70001 conv=notrunc status=none
                truncate -s 63457 numbers
                echo more >> numbers
            )
        done
        touch plain
        chattr +C plain
        seq 9000 >> plain
        cp --reflink=always zlib/numbers "the same"
        printf new | dd of="the same" bs=1 seek=50000 conv=notrunc status=none
        for i in $(seq 40); do ln plain "one of many names for the same file, number $i"; done
        cd ..
        btrfs -q subvolume snapshot -r root home/before
        echo late > root/late
        rm root/a/short
    )
    umount "$D"
    mount -o loop,ro,subvolid=5 "$W/$name.img" "$D"
    finished "$name"
    # Where a subvolume was is an empty directory in a snapshot. Linux says "now" for its time.
    awk '$1 == "/home/before" { t = $7 } $1 == "/home/before/inner" { sub($7, t) } { print }' "$here/disks/$name.txt" > "$W/list"
    cp "$W/list" "$here/disks/$name.txt"
}
# btrfs_crash NAME SIZE NAMES mkfs.btrfs options: a disk whose last changes are only in its logs, one for
# each of two subvolumes. What nobody has asked to be safe is not there.
btrfs_crash() {
    local name=$1 size=$2 names=$3 began
    shift 3
    truncate -s "$size" "$W/$name.img"
    mkfs.btrfs -q -L "Linux files" "$@" "$W/$name.img"
    mount -o loop,commit=1000 "$W/$name.img" "$D"
    began=$(date +%s)
    (
        cd "$D"
        fill "$names"
        fill_linux
        btrfs -q subvolume create home
        mkdir home/ada
        seq 20000 > home/ada/letters
        for i in 1 2 3 4 5 6; do echo "$i" > "home/ada/file $i"; done
        ln home/ada/letters "home/ada/one more name"
        sync -f .
        # New ones, and in a new directory.
        mkdir a/new
        for i in $(seq 20); do echo "new $i" > "a/new/file $i"; done
        ln -s "$(printf 'far%.0s' $(seq 100))" a/new/link
        yes last | head -c 400000 > a/new/last
        sync a/new
        sync a/new/last
        # In the middle, at the end, and less than before.
        printf middle | dd of=a/numbers bs=1 seek=9000 conv=notrunc status=none
        sync a/numbers
        printf end >> many/last
        sync many/last
        truncate -s 5000 home/ada/letters
        fallocate -p -o 0 -l 4096 home/ada/letters
        sync home/ada/letters
        # Other names, and none.
        rm many/*3
        sync many
        mv "home/ada/file 1" "home/ada/another name"
        sync "home/ada/another name"
        mv "home/ada/file 2" "home/ada/file 3"
        sync "home/ada/file 3"
        rm "home/ada/file 4"
        echo again > "home/ada/file 4"
        sync "home/ada/file 4"
        ln "home/ada/file 5" home/five
        sync "home/ada/file 5"
        # Nobody has asked for these.
        echo lost > lost
        rm "home/ada/file 6"
        echo more >> tiny
    )
    cp "$W/$name.img" "$W/now.img"
    umount "$D"
    mv "$W/now.img" "$W/$name.img"
    btrfs inspect-internal dump-super "$W/$name.img" | grep -q "^log_root[^_]*[1-9]" || { echo "$name: nothing is in the log" >&2; exit 1; }
    [ $(($(date +%s) - began)) -lt 25 ] || { echo "$name: that took too long" >&2; exit 1; }
    cp "$W/$name.img" "$W/repaired.img"
    sleep 2
    began=$(date +%s)
    mount -o loop "$W/repaired.img" "$D"
    finished "$name"
    # For directories in which Linux has just removed a name it says "now".
    "$W/foreign_test" list "$W/$name.img" > "$W/ours"
    awk -v now="${began}000" 'NR == FNR { for (i = 2; $i != "dir" && i < NF; i++); if ($i == "dir") t[substr($0, 1, index($0, " dir "))] = $NF; next }
        { k = substr($0, 1, index($0, " dir ")); if (k != "" && k in t && $NF + 0 >= now + 0) sub($NF, t[k]); print }' "$W/ours" "$here/disks/$name.txt" > "$W/list"
    cp "$W/list" "$here/disks/$name.txt"
}
# btrfs_disks NAME DISKS KIND: one on several disks. Every block of its files is another one, and each file is
# in all pieces of a row. The disks are in one file, without what is empty on them.
btrfs_disks() {
    local name=$1 many=$2 kind=$3 i images=() loops=() options=rw
    ../../bin/omg --build raid_test.omg "$W/raid_test" > /dev/null
    for i in $(seq "$many"); do
        images+=("$W/$name$i.img")
        truncate -s 160M "$W/$name$i.img"
    done
    mkfs.btrfs -q -L "Linux files" -d "$kind" -m "$([ "$kind" = raid0 ] && echo raid1 || echo "$kind")" "${images[@]}" 2> /dev/null
    for i in "${images[@]}"; do loops+=("$(losetup -f --show "$i")"); done
    for i in "${loops[@]}"; do options+=",device=$i"; done
    mount -o "$options" "${loops[0]}" "$D"
    (
        cd "$D"
        mkdir a
        numbered 300 first > a/large
        numbered 20 other > a/small
        echo hello > a/tiny
        ln -s a/large link
        # Without sums.
        touch plain
        chattr +C plain
        numbered 200 plain >> plain
        # In the middle of rows.
        sync -f .
        numbered 30 new | dd of=a/large bs=4096 seek=50 conv=notrunc iflag=fullblock status=none
        for i in $(seq 40); do numbered 1 "$i" > "a/one $i"; done
    )
    "$W/foreign_test" tree "$D" > "$here/disks/$name.txt"
    umount "$D"
    losetup -d "${loops[@]}"
    "$W/raid_test" pack "$W/$name.pack" "${images[@]}"
    gzip -9 -n < "$W/$name.pack" > "$here/disks/$name.pack.gz"
    ls -l "$here/disks/$name".*
}
# numbered BLOCKS TEXT: that many blocks, and none is like another one.
numbered() { awk -v n="$1" -v t="$2" 'BEGIN { for (i = 0; i < n; i++) { l = sprintf("%s %d.", t, i); while (length(l) < 4095) l = l l; print substr(l, 1, 4095) } }'; }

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

# What FAT and exFAT can have. The characters of the last name take two units of UTF-16 each.
fill_fat() {
    mkdir -p a/b/c "with space" many
    echo hello > a/hello.txt
    seq 6000 > a/numbers
    printf tiny > tiny
    printf 1 > CAPITALS.TXT
    printf 2 > Both.Txt
    printf 3 > small.TXT
    printf 4 > two.dots.txt
    printf 5 > "$(printf 'long%.0s' $(seq 50))"
    printf 6 > 'größe 漢字'
    : > empty
    for i in $(seq 1 "$1"); do echo "$i" > "many/file number $i"; done
    # Clusters that others have left are in no order.
    for i in $(seq 20); do yes "hole $i" | head -c 5000 > "many/hole$i"; done
    printf 7 > many/last
}
gaps() { for i in $(seq 1 2 20); do echo "many/hole$i"; done; }
# fat NAME SIZE NAMES mkfs.vfat options. mtools writes it, and what is on it is what went there:
# times are even seconds.
fat() {
    local name=$1 size=$2 names=$3
    shift 3
    export TZ=UTC MTOOLS_SKIP_CHECK=1 LC_ALL=C.UTF-8
    truncate -s "$size" "$W/$name.img"
    mkfs.vfat -n "FAT DISK" "$@" "$W/$name.img" > /dev/null
    rm -rf "$W/files"
    mkdir "$W/files"
    (
        cd "$W/files"
        fill_fat "$names"
        find . -exec touch -d '2026-03-01 04:05:06' {} +
        touch -d '1980-01-01' tiny
        touch -d '2107-12-31 23:59:58' a/hello.txt
        mcopy -s -m -i "$W/$name.img" * ::/
        gaps | while read -r f; do
            rm "$f"
            mdel -i "$W/$name.img" "::/$f"
        done
        yes piece | head -c 60000 > pieces
        touch -d '2026-03-01 04:05:06' pieces many
        mcopy -m -i "$W/$name.img" pieces ::/
    )
    "$W/foreign_test" tree "$W/files" | sed -E 's/ dir [0-9]+ [0-9:]+ / dir 365 0:0 /; s/ file [0-9]+ [0-9:]+ / file 292 0:0 /' > "$here/disks/$name.txt"
    gzip -9 -n < "$W/$name.img" > "$here/disks/$name.img.gz"
    ls -l "$here/disks/$name".*
}
# exfat NAME SIZE NAMES SECTOR mkfs.exfat options
exfat() {
    local name=$1 size=$2 names=$3 sector=$4 loop
    shift 4
    truncate -s "$size" "$W/$name.img"
    loop=$(losetup --find --show --sector-size "$sector" "$W/$name.img")
    mkfs.exfat "$@" "$loop" > /dev/null
    mount.exfat-fuse "$loop" "$D" > /dev/null
    (
        cd "$D"
        fill_fat "$names"
        printf 8 > '😀 𝄞'
        gaps | xargs rm
        yes piece | head -c 60000 > pieces
        # The end of this one was never written.
        printf begin > unwritten
        truncate -s 200000 unwritten
        touch -d '2100-01-02 03:04:05.12' a/hello.txt
        touch -d '1980-01-01' tiny
    )
    umount "$D"
    mount.exfat-fuse -o ro "$loop" "$D" > /dev/null
    "$W/foreign_test" tree "$D" | sed -E 's/ dir [0-9]+ / dir 365 /; s/ file [0-9]+ / file 292 /' > "$here/disks/$name.txt"
    umount "$D"
    losetup -d "$loop"
    gzip -9 -n < "$W/$name.img" > "$here/disks/$name.img.gz"
    ls -l "$here/disks/$name".*
}

# Volumes of LVM, with nothing in them yet: foreign.sh fills them, and knows from this where they
# are. In pieces of 1 MiB, of which the first one begins at 1 MiB: "root" has 0 to 7, 13, 14, 17
# and 18, "home" 8 to 11, 15 and 16, and "swap" 12. Nothing is ever activated.
volumes() {
    local loop how=(--config "devices { use_devicesfile=0 filter=[\"a|^/dev/loop.*|\", \"r|.*|\"] } backup { backup=0 archive=0 }" -qq)
    truncate -s 21M "$W/$1.img"
    loop=$(losetup --show -f "$W/$1.img")
    vgcreate "${how[@]}" -s 1m --metadatasize 1020k Fedora "$loop"
    for made in root=8 home=4 swap=1; do lvcreate "${how[@]}" --driverloaded n -y -an -Zn -Wn -L "${made#*=}m" -n "${made%=*}" Fedora; done
    for made in root home root; do lvextend "${how[@]}" --driverloaded n -L +2m "Fedora/$made"; done
    vgcfgbackup "${how[@]}" -f "$W/$1.vg" Fedora
    grep 'pe_start\|"pv0", ' "$W/$1.vg"
    losetup -d "$loop"
    gzip -9 -n < "$W/$1.img" > "$here/disks/$1.img.gz"
    ls -l "$here/disks/$1".*
}

mkdir -p disks
for name in ${*:-ext4 inline ext2 crash clusters btrfs btrfs-old btrfs-crash btrfs-raid0 btrfs-raid10 btrfs-raid5 btrfs-raid6 xfs xfs-crash xfs-old ntfs asleep fat12 fat16 fat32 exfat exfat-4k lvm}; do
    case $name in
        ext4) linux ext4 12M 400 -b 4096 -J size=4 ;;
        inline) linux inline 6M 150 -b 1024 -I 256 -O ^metadata_csum,^has_journal,inline_data,meta_bg,^resize_inode ;;
        ext2) linux ext2 6M 150 -b 1024 -I 128 -O none ;;
        crash) crash crash 5M -O ^metadata_csum ;;
        clusters) crash clusters 6M -O bigalloc -C 4096 ;;
        btrfs) btrfs_disk btrfs 48M 200 -m single ;;
        btrfs-old) btrfs_disk btrfs-old 48M 60 --mixed --csum xxhash -O ^no-holes,^skinny-metadata,^extref,^free-space-tree ;;
        btrfs-crash) btrfs_crash btrfs-crash 48M 60 --mixed ;;
        btrfs-raid0) btrfs_disks btrfs-raid0 3 raid0 ;;
        btrfs-raid10) btrfs_disks btrfs-raid10 4 raid10 ;;
        btrfs-raid5) btrfs_disks btrfs-raid5 4 raid5 ;;
        btrfs-raid6) btrfs_disks btrfs-raid6 5 raid6 ;;
        xfs) xfs_disk xfs 32M 400 -d agcount=2 ;;
        xfs-crash) xfs_crash xfs-crash 32M 150 -d agcount=1 -l size=13m -b size=1024 -n size=4096 ;;
        xfs-old) xfs_crash xfs-old 32M 150 -m crc=0,finobt=0 -i size=256 -b size=512 -n size=4096 -d agcount=2 -l version=1,size=4m ;;
        ntfs) windows ntfs 12M 300 -c 4096 ;;
        asleep) windows asleep 6M 60 -c 512 ;;
        fat12) fat fat12 1440K 60 -F 12 ;;
        fat16) fat fat16 5M 150 -F 16 -s 2 ;;
        fat32) fat fat32 34M 150 -F 32 -s 1 ;;
        exfat) exfat exfat 5M 150 512 -L "Größe 漢字" -c 512 ;;
        lvm) volumes lvm ;;
        exfat-4k) exfat exfat-4k 8M 60 4096 -c 4096 ;;
    esac
done
