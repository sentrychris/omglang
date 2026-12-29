#!/bin/bash
# Makes the disks of Macs in tests/foreign/disks with macOS itself, and writes down what macOS says is on
# them. Only by hand, on a Mac on which `sudo` asks nothing, with Apple's compiler (GitHub's Macs are like
# that):
#
#   bin/omg --emit-c tests/foreign/foreign_test.omg foreign_test.c       # where there is an omg
#   bash tests/foreign/mac.sh foreign_test.c [NAME...]                   # on the Mac
#
# Every run makes other disks (times, identifiers), so there is no need for one unless something has to be
# added. The larger ones that we were tried with are described at the end of tools/os/foreign/README.md.

set -u
here=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d)
D=$W/disk
mkdir "$D" "$W/state"
cc -O1 -w "$1" -o "$W/foreign_test" -lm
cc -O1 -w "$here/mac_pack.c" -o "$W/pack" -lcompression
printf '#include <unistd.h>\nint main(int n, char **a) { return link(a[1], a[2]); }\n' > "$W/ln.c"
printf '#include <fcntl.h>\n#include <sys/attr.h>\n#include <sys/snapshot.h>\nint main(int n, char **a) { return fs_snapshot_create(open(a[1], O_RDONLY), a[2], 0); }\n' > "$W/snap.c"
cc -w "$W/ln.c" -o "$W/ln"
cc -w "$W/snap.c" -o "$W/snap"
shift

attach() { hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$1" | head -1 | awk '{print $1}'; }
detach() { hdiutil detach "$1" > /dev/null || { sleep 2; hdiutil detach -force "$1"; }; }
volume() { diskutil apfs list | grep -o "disk[0-9]*s1" | tail -1; }
# list DIRECTORY NAME: what macOS says is there. It has other numbers for devices, and on HFS+ takes letters
# with accents apart, which omg-mount puts together.
list() {
    sudo "$W/foreign_test" tree "$1" | python3 -c '
import re, sys, unicodedata
for l in sys.stdin.buffer.read().decode().splitlines():
    if "hfs" in sys.argv[1]: l = unicodedata.normalize("NFC", l)
    sys.stdout.buffer.write((re.sub(" block 16777219$", " block 259", l) + "\n").encode())' "$2" > "$here/disks/$2.txt"
}
# mount_it NAME DEVICE OPTIONS
mount_it() {
    local name=$1 dev=$2
    shift 2
    case $name in
        apfs*) sleep 1; sudo mount_apfs "$@" "/dev/$(volume)" "$D" ;;
        *) sudo mount_hfs "$@" "$dev" "$D" ;;
    esac
}
save() { gzip -9 -n < "$W/$1.img" > "$here/disks/$1.img.gz"; ls -l "$here/disks/$1".*; }
# macOS writes down what changes, for Spotlight and Time Machine. Not here.
quiet() { sudo mkdir .fseventsd; sudo touch .fseventsd/no_log; }

fill() {
    mkdir -p a/b/c "with space" many packed
    echo hello > a/hello.txt
    seq 6000 > a/numbers
    ln a/numbers a/b/linked
    : > a/empty
    echo x > "größe.txt"
    echo y > "漢字"
    echo z > "😀 smile"
    echo c > "a:colon"
    echo long > "$(printf 'n%.0s' $(seq 255))"
    echo longer > "$(printf '漢%.0s' $(seq 200))"
    for i in $(seq "$1"); do echo "$i" > "many/file $i"; done
    ln -s a/hello.txt link
    ln -s "$(printf 'far/%.0s' $(seq 250))" far
    # On APFS a hole, and a file that shares its pieces with another one.
    mkfile -n 3m a/hole
    echo middle | dd of=a/hole bs=1 seek=2000000 conv=notrunc 2> /dev/null
    cp -c a/numbers a/clone 2> /dev/null || cp a/numbers a/clone
    echo changed | dd of=a/clone bs=1 seek=9000 conv=notrunc 2> /dev/null
    xattr -w test value a/hello.txt
    xattr -w large "$(seq 3000)" a/hello.txt
    chmod 640 a/hello.txt
    chflags hidden a/empty
    mkfifo pipe
    sudo mknod device b 1 3
    sudo chown 501:12 a/empty
    pieces
    touch -t 196901020304.05 a/b/c
    touch -t 203901020304.05 a/hello.txt
    touch -t 210001020304.05 a/b/linked
}
# Files that grow in turn are in many pieces.
pieces() {
    local i k
    for k in $(seq 30); do
        for i in 0 1 2; do yes "$i $k" | head -c 4096 >> pieces$i; sync pieces$i; done
        echo $k > between$k
    done
    rm between*[02468]
}
packed() {
    local i k
    seq 40000 > packed/big
    seq 300 > packed/small
    head -c 5000 /dev/urandom > packed/noise
    for i in big small noise; do ditto --hfsCompression packed/$i packed/zlib-$i; done
    for k in 3 7 9 11; do cp packed/small packed/$k-small; "$W/pack" $k packed/$k-small; done
    for k in 8 10 12; do for i in big small noise; do cp packed/$i packed/$k-$i; "$W/pack" $k packed/$k-$i; done; done
    for k in packed/*-*; do cmp "$k" "packed/${k##*-}" || exit 1; done
}
# Time Machine makes links to directories on HFS+. macOS allows it when the two are not too close.
backups() {
    mkdir -p backup/first/files/deep backup/second
    echo one > backup/first/files/one
    echo two > backup/first/files/deep/two
    sudo "$W/ln" backup/first/files backup/second/files
}
# What is only in the journal or in the newest checkpoint when the power fails.
late() {
    rm -r many/*3 a/b
    mkdir a/new
    mv many a/more
    ln -s "$(printf 'far%.0s' $(seq 100))" a/new/link
    for i in $(seq 30); do echo "new $i" > "a/new/file $i"; done
    printf cut > a/numbers
    seq 30000 > a/new/last
}

# apfs NAME SIZE newfs_apfs options, hfs NAME SIZE newfs_hfs options: a disk with nothing else on it
apfs() {
    local name=$1 size=$2 dev
    shift 2
    mkfile -n "$size" "$W/$name.img"
    dev=$(attach "$W/$name.img")
    newfs_apfs "$@" "$dev"
    mount_it "$name" "$dev"
    made "$name" "$dev"
}
hfs() {
    local name=$1 size=$2 dev
    shift 2
    mkfile -n "$size" "$W/$name.img"
    dev=$(attach "$W/$name.img")
    newfs_hfs "$@" "$dev" > /dev/null
    mount_it "$name" "$dev"
    made "$name" "$dev"
}
made() {
    local name=$1 dev=$2 states="" s
    sudo chown "$(id -u)" "$D"
    case $name in
        *-crash)
            (cd "$D" || exit; quiet; fill 60; sync; sleep 2; late; sync a/new/last; cp -c "$W/$name.img" "$W/now.img")
            sudo umount "$D"
            detach "$dev"
            mv "$W/now.img" "$W/$name.img"
            cp "$W/$name.img" "$W/repaired.img"
            dev=$(attach "$W/repaired.img")
            mount_it "$name" "$dev"
            list "$D" "$name"
            ;;
        *-states)
            (cd "$D" || exit; quiet; mkdir -p a/b; seq 3000 > a/numbers; echo one > one; echo x > a/b/x; ln one two; sync)
            sudo "$W/snap" "$D" first
            (cd "$D" && rm one a/b/x; seq 5000 > a/numbers; echo new > new; mkdir c; sync)
            sudo "$W/snap" "$D" com.apple.TimeMachine.2026-12-24-101500.local
            (cd "$D" && rm -r a; echo last > two; seq 700 > c/more; sync)
            list "$D" "$name"
            for s in first com.apple.TimeMachine.2026-12-24-101500.local; do
                sudo mount_apfs -o rdonly -s "$s" "/dev/$(volume)" "$W/state"
                list "$W/state" "$name-$(printf %s "$s" | cut -c1-5)"
                sudo umount "$W/state"
            done
            ;;
        *)
            (cd "$D" || exit; quiet; fill 150; packed; case $name in hfs*) backups ;; esac)
            # Some times are not on the disk as macOS remembers them.
            sudo umount "$D"
            mount_it "$name" "$dev" -o rdonly
            list "$D" "$name"
            ;;
    esac
    sudo umount "$D"
    detach "$dev"
    save "$name"
}
# As Disk Utility makes it: a table of partitions, and three volumes that share the room. One is encrypted.
several() {
    local dev c v part
    for v in One Two Secret; do [ ! -e "/Volumes/$v" ] || { echo "there is a disk $v already" >&2; return; }; done
    mkfile -n 200m "$W/apfs-several.img"
    dev=$(attach "$W/apfs-several.img")
    diskutil partitionDisk "$dev" GPT APFS One 100% > /dev/null
    c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}')
    diskutil apfs addVolume "$c" APFS Two > /dev/null
    diskutil apfs addVolume "$c" APFSX Secret -passphrase "größe 1" -passphraseHint "how large" > /dev/null
    for v in One Two Secret; do
        sudo diskutil enableOwnership "/Volumes/$v" > /dev/null
        sudo chown "$(id -u)" "/Volumes/$v"
        (cd "/Volumes/$v" || exit; quiet; echo "$v" > "in $v"; mkdir "a $v"; seq 3000 > "a $v/numbers"; sync)
        part=$(diskutil info -plist "/Volumes/$v" | plutil -extract DeviceIdentifier raw -)
        diskutil unmount "$part" > /dev/null
        diskutil mount readOnly "$part" > /dev/null
        list "/Volumes/$v" "apfs-several-$v"
    done
    diskutil unmountDisk force "$c" > /dev/null
    detach "$dev"
    save apfs-several
}

for name in ${*:-apfs apfs-exact apfs-crash apfs-states apfs-several hfs hfsx hfs-crash}; do
    echo "--- $name"
    case $name in
        apfs) apfs "$name" 40m -v "Mac files" ;;
        apfs-exact) apfs "$name" 60m -e -b 16384 -v "Exact files" ;;
        apfs-crash) apfs "$name" 40m -v "Mac files" ;;
        apfs-states) apfs "$name" 40m -v "Kept files" ;;
        apfs-several) several ;;
        hfs) hfs "$name" 40m -J 512k -v "Old Mac" ;;
        hfsx) hfs "$name" 40m -s -b 512 -v "Old exact" ;;
        hfs-crash) hfs "$name" 40m -J 512k -v "Old Mac" ;;
    esac
done
rm -rf "$W"
