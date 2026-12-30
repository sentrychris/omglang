#!/bin/bash
# Disks of Linux (ext4, ext3, ext2, btrfs, XFS), Windows (NTFS, FAT, exFAT, BitLocker) and Macs
# (APFS, HFS+), which tools/os/foreign reads.
#
# The disks in tests/foreign/disks were made by the real Linux, ntfs-3g, exfat-fuse and mtools, with
# tests/foreign/make.sh, and those of Macs by macOS on GitHub, with tests/foreign/mac.sh. The lists beside them are what those say is on them. BitLocker is
# put around some of them by tests/foreign/lock.omg. Where
# there is a root and FUSE, omg-mount shows them as ordinary files to the real Linux as well.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Disks of Linux, Windows and Macs (tools/os/foreign)"

FG_W="$TMPDIR_TEST/foreign"
mkdir -p "$FG_W"
FG_DISKS=$PWD/tests/foreign/disks

assert_eq "omg --check finds nothing wrong with them" "" "$("$OMG_NATIVE" --check tools/os/foreign/mount.omg 2>&1)"
for fg_pair in "tests/foreign/foreign_test.omg test" "tests/foreign/lock.omg lock" "tests/foreign/linux.omg linux" "tests/foreign/ntfs_test.omg ntfs" "tests/foreign/ext4_test.omg ext" "tests/foreign/raid_test.omg raid" "tests/foreign/core.omg core" "tools/os/foreign/mount.omg omg-mount"; do
    read -r fg_file fg_name <<< "$fg_pair"
    if build_for_test "$fg_file" "$FG_W/$fg_name" > /dev/null 2>&1; then
        pass "$fg_file builds"
    else
        fail "$fg_file builds"
    fi
done

fg_what() {
    case $1 in
        ext4) echo "an ext4 as Linux makes it today" ;;
        inline) echo "an ext4 with small files inside of their inodes" ;;
        ext2) echo "an ext2 with lists of blocks" ;;
        crash) echo "an ext4 after a crash, with changes that are only in its journal" ;;
        clusters) echo "the same with checksums, and with clusters of blocks" ;;
        btrfs) echo "a btrfs with subvolumes, a snapshot and packed files" ;;
        btrfs-old) echo "a btrfs with everything twice, small nodes and other sums" ;;
        btrfs-crash) echo "a btrfs after a crash, with what programs had saved in its logs" ;;
        xfs) echo "an XFS as Linux makes it today" ;;
        xfs-crash) echo "an XFS after a crash, with changes that are only in its log" ;;
        xfs-old) echo "the same of the kind from before 2014, without checksums" ;;
        apfs) echo "an APFS as macOS makes it today" ;;
        apfs-exact) echo "an APFS with larger blocks, where large and small letters are different" ;;
        apfs-crash) echo "an APFS after a crash" ;;
        hfs) echo "an HFS+ as Macs had it before 2017" ;;
        hfsx) echo "an HFS+ with small blocks, where large and small letters are different" ;;
        hfs-crash) echo "an HFS+ after a crash, with changes that are only in its journal" ;;
        ntfs) echo "an NTFS" ;;
        asleep) echo "an NTFS with clusters of 512 bytes, whose Windows is asleep" ;;
        fat12) echo "a floppy disk with FAT12" ;;
        fat16) echo "a FAT16" ;;
        fat32) echo "a FAT32" ;;
        exfat) echo "an exFAT" ;;
        exfat-4k) echo "an exFAT on a disk with sectors of 4096 bytes" ;;
    esac
}
FG_ALL="ext4 inline ext2 crash clusters btrfs btrfs-old btrfs-crash xfs xfs-crash xfs-old apfs apfs-exact apfs-crash hfs hfsx hfs-crash ntfs asleep fat12 fat16 fat32 exfat exfat-4k"
for fg_name in $FG_ALL; do
    gzip -dc "$FG_DISKS/$fg_name.img.gz" > "$FG_W/$fg_name.img"
    "$FG_W/test" list "$FG_W/$fg_name.img" 2>&1 | tr -d '\r' > "$FG_W/$fg_name.got" &
done
wait
for fg_name in $FG_ALL; do
    assert_eq "$(fg_what "$fg_name"): every file is the same" "" "$(diff "$FG_DISKS/$fg_name.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
done
for fg_name in $FG_ALL; do "$FG_W/test" short "$FG_W/$fg_name.img" 2>&1 | tr -d '\r' > "$FG_W/$fg_name.short" & done
wait
assert_eq "and still is when next to nothing of a disk is remembered" "" \
    "$(for n in $FG_ALL; do diff -q "$FG_W/$n.got" "$FG_W/$n.short" > /dev/null || echo "$n"; done)"

# Files on several disks. Only those in /plain have no sums, so nobody can see that they are damaged.
fg_raid() {
    gzip -dc "$FG_DISKS/btrfs-$1.pack.gz" > "$FG_W/$1.pack"
    "$FG_W/raid" list "$FG_W/$1.pack" 2>&1 | tr -d '\r' > "$FG_W/$1.got"
    "$FG_W/raid" look "$FG_W/$1.pack" "$2" "${OMG_FOREIGN_SEED:-1}" 2>&1 | tr -d '\r' > "$FG_W/$1.looked"
}
for fg_pair in "raid0 0" "raid10 1" "raid5 1" "raid6 2"; do
    # shellcheck disable=SC2086
    fg_raid $fg_pair &
done
wait
for fg_name in raid0 raid10 raid5 raid6; do
    assert_eq "a btrfs on several disks, as $fg_name: every file is the same" "" "$(diff "$FG_DISKS/btrfs-$fg_name.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
done
assert_eq "raid0, without some of its disks or with wrong bytes: errors, and nothing wrong" "in any order: all
without one: some
without two: some
one is damaged: some, /plain can be wrong
one is old: some" "$(cat "$FG_W/raid0.looked")"
assert_eq "raid10: one can be missing" "in any order: all
without one: all
without two: some
one is damaged: some, /plain can be wrong
one is old: all" "$(cat "$FG_W/raid10.looked")"
assert_eq "raid5: one can be missing" "in any order: all
without one: all
without two: none
one is damaged: some, /plain can be wrong
one is old: all" "$(cat "$FG_W/raid5.looked")"
assert_eq "raid6: two can be missing" "in any order: all
without one: all
without two: all
two are damaged: some, /plain can be wrong
two are old: all" "$(cat "$FG_W/raid6.looked")"

assert_eq "it says when Windows is only asleep" "1" "$("$FG_W/test" notes "$FG_W/asleep.img" 2>&1 | grep -c '^Windows is only asleep')"
assert_eq "and nothing when all is well" "" "$(for n in ${FG_ALL/asleep/}; do "$FG_W/test" notes "$FG_W/$n.img" 2>&1; done)"

assert_eq "what is wrong or strange on an ext2" "short: this is no file
a: this is no file
pipe: this is no file
dev: this is no file" "$("$FG_W/test" linux "$FG_W/ext2.img" "$FG_W/harm.img" 2>&1 | tr -d '\r')"
assert_eq "it says when a part of the journal is wrong" "1" "$("$FG_W/test" journal "$FG_W/clusters.img" 2>&1 | grep -c 'Its latest changes may be missing')"
assert_eq "what is wrong or strange on a btrfs" "copies: 2, true
one is wrong: true
both are: damaged: file N: its sum is wrong
the other one is: true
places that cannot be read: true, the disk cannot be read
the top of the trees: true
an old one: damaged: a part of one of its trees
as it is: nothing
something new: not supported: this btrfs has something new in it that is not known here (0x10000000000)
a new kind of sums: not supported: this btrfs has sums of a kind that is not known here
after a crash: Linux was not shut down. What programs have saved in the last half minute before that may be missing here.
two disks: This is one of 2 disks of a btrfs. What is only on the others cannot be read.
another one of them: not supported: this is on another disk of this btrfs, or on several of them
without its files: not supported: this is the image of a btrfs without its files
half changed: not supported: btrfstune had begun to change this btrfs, and has not finished
too large: damaged: it is larger than the disk
blocks: damaged: the size of a block" "$("$FG_W/test" btrfs "$FG_W/btrfs-old.img" 2>&1 | tr -d '\r')"
assert_eq "what is wrong or strange on an XFS" "as it is: nothing
something new: not supported: this XFS has something new in it that is not known here (0x100)
damage that Linux has found: Linux has found damage on this disk. Some files may be damaged or missing.
the log elsewhere: The journal of this disk is on another one. If Linux was not shut down, its latest changes are missing here.
a new version: not supported: this XFS is newer than those that are known here
a very old one: not supported: this XFS is of a kind that Linux has not made since 2002
too large: damaged: it is larger than the disk
blocks: damaged: the size of a block
a file: no error
on a disk for that: not here: this file is on another disk
another number: damaged: inode N
behind the end: damaged: something lies behind the end
a wrong sum: damaged: inode N
its last record: [\"Linux was not shut down, and its journal ends in the middle. Its latest changes may be missing here.\"]
the first that is needed: [\"Linux was not shut down, and its journal ends in the middle. Its latest changes may be missing here.\"]
records: true
with more in it than there is: [\"Linux was not shut down, and its journal is damaged. Its latest changes are missing here.\"]" \
    "$("$FG_W/test" xfs "$FG_W/xfs.img" "$FG_W/xfs-crash.img" 2>&1 | tr -d '\r')"
assert_eq "what is wrong or strange on an APFS" "as it is: nothing
on two disks: not supported: this is a Fusion drive, whose files are on two disks
something new: not supported: this APFS is of a kind that is not known here (0x1002)
the first version: not supported: this APFS is of a kind that is not known here (0x0)
too large: damaged: none of its first blocks is whole
blocks: damaged: the size of a block
in pieces: not supported: the first blocks of this APFS are in pieces
a volume with something new: not supported: this volume has something new in it that is not known here (0x100)
that a Mac is restoring: A Mac has not finished restoring the files on this volume. Some may be missing.
that belongs to one Mac: encrypted: only the Mac that this disk belongs to can open it
without a volume: not supported: there is no volume on this disk
a snapshot that is not there: damaged: a snapshot is missing
the newest of its first blocks is wrong: nothing, true
all are: damaged: none of its first blocks is whole
the volume is: damaged: one of its volumes
and now: true
[\"Older states of these files are in the folder .snapshots, which lists do not show.\"]
[\"its number\", \"by hand:1\", \"2026-12-24-101500\", \"com.apple.TimeMachine.2026-12-24-101500.backup\"], in a list: false
2026-12-24-101500: true
by hand:1: true
each file has its number: true
nothing else: , this is a directory, damaged: the number of a file
[\"The backups of Time Machine are in the folder Time Machine.\"], in a list: true, 4
damaged: What this volume keeps of earlier times cannot be read." "$("$FG_W/test" mac "$FG_W/apfs.img" 2>&1 | tr -d '\r')"
assert_eq "what is wrong or strange on an HFS+" "as it is: nothing
without a journal, and not ejected: This disk was not ejected on the Mac. Some files may be damaged.
ejected: nothing
too large: damaged: it is larger than the disk
blocks: damaged: the size of a block
the first is none of it: damaged: its first block
the journal is on another disk: nothing, and if it was not ejected: This disk was not ejected on the Mac, and its journal cannot be used. The latest changes are missing here.
the journal is never used: nothing, and if it was not ejected: nothing
the journal is damaged: nothing, and if it was not ejected: This disk was not ejected on the Mac, and its journal cannot be used. The latest changes are missing here.
what was there before: not supported: this disk has the HFS that Macs used before 1998
with an HFS+ in it: true
a link that nobody had written yet: link, 0 bytes
14 packed files that nothing is known of: 14 errors
after a crash: nothing
when nobody knew of the newest changes: true
or only of the first: true
the last of them is damaged: nothing, not the newest
in the middle: This disk was not ejected on the Mac, and its journal cannot be used. The latest changes are missing here.
in a block: the same each time" \
    "$("$FG_W/test" hfs "$FG_W/hfs.img" "$FG_W/hfs-crash.img" 2>&1 | tr -d '\r')"
assert_eq "what Apple's own program has packed is unpacked, and what is rare in the way of Windows" "158 bytes: true, and one more: damaged: compressed data
53 bytes: true, and one more: damaged: compressed data
183 bytes: true, and one more: damaged: compressed data
hello world, and one more: damaged: compressed data
zlib: true, with something behind it: true, without its sum: true, other contents without an error for one wrong bit: 0" "$("$FG_W/test" unpacked 2>&1 | tr -d '\r')"
fg_harm=()
for fg_name in loop hfs-tree apfs-tree states slash names attributes ring written; do
    gzip -dc "$FG_DISKS/harm-$fg_name.img.gz" > "$FG_W/harm-$fg_name.img"
    fg_harm+=("$FG_W/harm-$fg_name.img")
done
assert_eq "disks that were made to do harm give an error, and soon" "harm-loop: a damaged: where file 16 is
harm-hfs-tree: damaged: one of its trees
harm-apfs-tree: damaged: one of its trees
harm-states: What this volume keeps of earlier times cannot be read.
harm-slash: Older states of these files are in the folder .snapshots, which lists do not show. :etc:shadow:aaaaa
harm-names: The volume X^[]0;owned^G^[[31mRED
omg-mount: all is well is not shown (not supported: this volume has something new in it that is not known here (0x4000)). a
harm-attributes: f000 damaged: the compressed file 100
harm-ring: damaged: none of its first blocks is whole
harm-written: damaged: none of its first blocks is whole
a list in itself: damaged: what Core Storage has written about this disk
groups in groups: true" "$("$FG_W/test" harm "${fg_harm[@]}" 2>&1 | tr -d '\r' | sed $'s/\e/^[/g; s/\a/^G/g')"
assert_eq "what is wrong or strange on an NTFS" "notes: 0
Windows is only asleep or was not shut down properly
closed: 0
used again: damaged: file is not the one that was meant
unknown: not supported: a program looks after the contents of this file (0xc0000004)
moved away: not here: only the name of this file is on this disk
in the cloud: not here: only the name of this file is on this disk
here as well: no error
remembered: true" "$("$FG_W/test" windows "$FG_W/ntfs.img" 2>&1 | tr -d '\r' | sed 's/,.*//; s/file [0-9]* is/file is/')"

assert_eq "what is wrong or strange on an exFAT" "two bytes were written: [104, 101, 0, 0, 0, 0]
more than there are: damaged: the size of a file
somewhere else: damaged: where a file is
two hours east of London: -7200 s
a wrong checksum: damaged: the names in a directory
This disk was pulled out while something was written to it. Its latest files can be damaged.
without an end: damaged: a directory has no end" "$("$FG_W/test" exfat "$FG_W/exfat.img" 2>&1 | tr -d '\r')"

# --- disks that Windows has encrypted ---

# Each password takes some seconds, for whoever makes the disk and for whoever opens it.
FG_KEY=363770-230505-096371-652674-567006-579150-291038-408111
# locked NAME IMAGE METHOD SECTOR SECRET WAY...
fg_locked() {
    local name=$1 image=$2 secret=$5
    "$FG_W/lock" "$FG_W/$image.img" "$FG_W/$name.img" "$3" "$4" "${@:6}" &&
        "$FG_W/test" list "$FG_W/$name.img" "$secret" 2>&1 | tr -d '\r' > "$FG_W/$name.got"
}
fg_locked bit-xts asleep 32773 512 größe "recovery=$FG_KEY" password=größe "file=$FG_W/key.BEK" &
fg_locked bit-4k exfat-4k 32772 4096 "$FG_KEY" "recovery=$FG_KEY" &
fg_locked bit-togo exfat 32770 512 secret togo password=secret &
fg_locked bit-old fat16 32769 512 secret password=secret &
"$FG_W/lock" "$FG_W/ntfs.img" "$FG_W/bit-open.img" 32771 512 open &
wait
for fg_pair in "bit-xts asleep a disk of today with its password" "bit-4k exfat-4k with sectors of 4096 bytes and its recovery key" \
    "bit-togo exfat a stick" "bit-old fat16 a disk of Windows 7"; do
    read -r fg_name fg_image fg_text <<< "$fg_pair"
    assert_eq "BitLocker, $fg_text: every file is the same" "" "$(diff "$FG_DISKS/$fg_image.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
done
"$FG_W/test" list "$FG_W/bit-xts.img" "@$FG_W/key.BEK" 2>&1 | tr -d '\r' > "$FG_W/key.got"
assert_eq "BitLocker, with a file that has the key" "" "$(diff "$FG_DISKS/asleep.txt" "$FG_W/key.got" 2>&1 | head -8)"
"$FG_W/test" list "$FG_W/bit-open.img" 2>&1 | tr -d '\r' > "$FG_W/open.got"
assert_eq "BitLocker, before it is locked" "" "$(diff "$FG_DISKS/ntfs.txt" "$FG_W/open.got" 2>&1 | head -8)"
assert_eq "what is wrong or strange with BitLocker" "two copies are damaged: []
The list of BitLocker's keys on this disk is damaged. Copy what you need, and do not go on using the disk.
a place that cannot be read: 1
damaged: the checksum of BitLocker's keys
not supported: Windows is not ready with encrypting this disk. Start it, and let it finish
c59af9f73ccb4749
c59af9f73ccb4749
c59af9f73ccb4749
There is a slip in group 3 of the recovery key, 096372.
A recovery key has 8 groups of 6 digits, and this has 7.
no recovery key
no recovery key" "$("$FG_W/test" locked "$FG_W/bit-open.img" 2>&1 | tr -d '\r')"
assert_eq "a list of keys with wrong numbers in it" "open, or an error" "$("$FG_W/test" keys "$FG_W/bit-open.img" "${OMG_FOREIGN_SEED:-1}" 1000 2>&1 | tr -d '\r')"

# --- disks that Macs encrypted before there was APFS ---

# fg_core NAME HOW...
fg_core() {
    local name=$1; shift
    "$FG_W/core" "$FG_W/hfs.img" "$FG_W/$name.img" größe "$@" && "$FG_W/test" list "$FG_W/$name.img" größe 2>&1 | tr -d '\r' > "$FG_W/$name.got"
}
fg_core core &
fg_core core-pieces later torn round pieces moved packed first &
fg_core core-plain plain moved &
fg_core core-all packed pieces moved &
for fg_name in turning start two others; do "$FG_W/core" "$FG_W/hfs.img" "$FG_W/core-$fg_name.img" größe "$fg_name" & done
wait
for fg_pair in "core a stick" "core-pieces after a crash, with one of its lists damaged, and in pieces" "core-plain one that is not encrypted" "core-all with a long list of keys"; do
    read -r fg_name fg_text <<< "$fg_pair"
    assert_eq "FileVault 2, $fg_text: every file is the same" "" "$(diff "$FG_DISKS/hfs.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
done
assert_eq "and what cannot be opened" "omg-mount: not supported: The Mac is not ready with encrypting this disk, or with taking that back. Attach it to the Mac, and let it finish
omg-mount: not supported: a Mac starts from this disk, and what opens it is on another partition, which is not known here
omg-mount: not supported: there are several volumes in this Core Storage
omg-mount: not supported: this is only one of the disks of a Core Storage" "$(for n in turning start two others; do "$FG_W/omg-mount" --look "$FG_W/core-$n.img" 2>&1 | tr -d '\r'; done)"
assert_eq "--look says what it is, and the hint" '{"kind":"corestorage","label":"Größe <1>"|"notes":["The hint for its password is: Tea & cake"],"locked":true,"ways":["password"],"ids":[]}' \
    "$("$FG_W/omg-mount" --look "$FG_W/core.img" 2>&1 | tr -d '\r' | sed 's/,"size.*"free":0,/|/')"
assert_eq "a wrong password" "omg-mount: encrypted: That is not its password." "$(echo Größe | "$FG_W/omg-mount" --input --list "$FG_W/core.img" 2>&1 | tr -d '\r')"
for fg_name in core core-all; do "$FG_W/test" core "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" 100 größe > "$FG_W/$fg_name.sums" 2>&1 & done
wait
for fg_name in core core-all; do
    assert_eq "$fg_name: wrong lists with sums that are right" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.sums")"
done

# --- LVM, and disks that Linux has encrypted ---

# fg_volume DISK IMAGE PIECE...: into these pieces of 1 MiB. make.sh says which are whose.
fg_volume() {
    local disk=$1 image=$2 i=0 piece
    shift 2
    for piece in "$@"; do
        dd if="$FG_W/$image.img" of="$FG_W/$disk.img" bs=1M count=1 skip=$i seek=$((piece + 1)) conv=notrunc 2> /dev/null
        i=$((i + 1))
    done
}
FG_ROOT="0 1 2 3 4 5 6 7 13 14 17 18"
gzip -dc "$FG_DISKS/lvm.img.gz" > "$FG_W/lvm.img"
cp "$FG_W/lvm.img" "$FG_W/nothing.img"
fg_volume lvm ext4 $FG_ROOT
cp "$FG_W/lvm.img" "$FG_W/lvm-one.img"
fg_volume lvm inline 8 9 10 11 15 16
"$FG_W/test" list "$FG_W/lvm-one.img" 2>&1 | tr -d '\r' > "$FG_W/lvm-one.got"
assert_eq "LVM with one volume: every file is the same" "" "$(diff "$FG_DISKS/ext4.txt" "$FG_W/lvm-one.got" 2>&1 | head -8)"
"$FG_W/test" list "$FG_W/lvm.img" 2>&1 | tr -d '\r' > "$FG_W/lvm.got"
assert_eq "LVM with two: each is a directory" "$(cat "$FG_DISKS/ext4.txt" "$FG_DISKS/inline.txt" | cksum)" \
    "$( (sed -n 's/^\/root\//\//p' "$FG_W/lvm.got"; sed -n 's/^\/home\//\//p' "$FG_W/lvm.got") | cksum)"
assert_eq "and there is nothing else" "2" "$(grep -v -c '^/\(root\|home\)/' "$FG_W/lvm.got")"
assert_eq "volumes that cannot be read" "server fine: 16777216 bytes, [2] first
server far: not supported: a part of this volume of LVM is on another disk
server both: not supported: a part of this volume of LVM is on another disk
server safe: not supported: a volume of LVM of the kind raid1
server behind: damaged: what LVM has written about this disk
Linux files: true, [\"The volume root is not shown (what is on it is nothing that omg-mount can read).\"]
numbers: [true, true, true], 4, true" "$("$FG_W/test" volumes "$FG_W/ext2.img" 2>&1 | tr -d '\r')"
assert_eq "which volumes of LVM can be changed, and what is written gets where it belongs" "both: [\"root\", \"home\"]
one without WRITE: [\"root\"]
one that is being moved: [\"root\"]
one with a snapshot: [\"root\"]
one on top of the other: []
one on top of what is hidden: []
a group to be read: []
of several computers: []
of another computer: []
8192 bytes: true, nothing beside them: true, 1" "$("$FG_W/test" volumes-written 2>&1 | tr -d '\r')"

# fg_encrypted NAME IMAGE VERSION CIPHER KEY HASH KDF SECTOR PASSWORD...: with the last password
fg_encrypted() {
    "$FG_W/linux" "$FG_W/$2.img" "$FG_W/$1.img" "${@:3}" && "$FG_W/test" list "$FG_W/$1.img" "${@: -1}" 2>&1 | tr -d '\r' > "$FG_W/$1.got"
}
fg_encrypted luks-new lvm-one 2 aes-xts-plain64 64 sha256 argon2id 4096 größe &
fg_encrypted luks-2018 ext2 2 aes-xts-plain64 64 sha256 argon2i 512 first größe &
fg_encrypted luks-1 inline 1 aes-xts-plain64 64 sha256 pbkdf2 512 first second größe &
fg_encrypted luks-old ext2 1 aes-cbc-essiv:sha256 32 sha1 pbkdf2 512 größe &
fg_encrypted luks-grub ext2 2 aes-xts-plain64 32 sha512 pbkdf2 512 größe &
fg_encrypted luks-cbc ext2 2 aes-cbc-plain64 16 sha256 argon2id 512 größe &
wait
for fg_pair in "luks-new ext4 as Ubuntu does it, with LVM inside" "luks-2018 ext2 LUKS2 with Argon2i, the second password" "luks-1 inline LUKS1, the third password" \
    "luks-old ext2 LUKS1 from before 2013" "luks-grub ext2 LUKS2 with PBKDF2, for GRUB" "luks-cbc ext2 LUKS2 with CBC"; do
    read -r fg_name fg_image fg_text <<< "$fg_pair"
    assert_eq "$fg_text: every file is the same" "" "$(diff "$FG_DISKS/$fg_image.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
    if command -v cryptsetup > /dev/null; then
        printf größe | cryptsetup open --type luks --test-passphrase --key-file - "$FG_W/$fg_name.img" 2>&1
        assert_eq "cryptsetup opens that, too" "0" "$?"
    fi
done
for fg_name in lvm luks-new luks-2018 luks-1; do
    "$FG_W/test" keys "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" 300 größe 2>&1 | tr -d '\r' > "$FG_W/$fg_name.got" &
done
wait
for fg_name in lvm luks-new luks-2018 luks-1; do
    assert_eq "$fg_name: with wrong numbers in what it begins with" "open, or an error" "$(cat "$FG_W/$fg_name.got")"
done

# --- the command, without mounting anything ---

fg_mount() { "$FG_W/omg-mount" "$@" 2>&1 | tr -d '\r'; }
# Three volumes of a Mac. One of them is encrypted.
gzip -dc "$FG_DISKS/apfs-several.pack.gz" > "$FG_W/several.pack"
mkdir "$FG_W/several"
"$FG_W/raid" unpack "$FG_W/several.pack" "$FG_W/several"
assert_eq "an APFS with three volumes, one is encrypted: every file is the same" "" \
    "$("$FG_W/test" list "$FG_W/several/1.img" "größe 1" 2>&1 | tr -d '\r' | grep '^/.*/' | LC_ALL=C sort | diff "$FG_DISKS/apfs-several.txt" - | head -8)"
assert_eq "--look says so, with the hint" '{"kind":"apfs","label":"Secret"|"notes":["The hint for its password is: how large"],"locked":true,"ways":["password"],"ids":[],"optional":true}' \
    "$(fg_mount --look "$FG_W/several/1.img" | sed 's/,"size.*"free":0,/|/')"
assert_eq "without its password the others are there" "One/ Two/ One/ Two/" "$({ echo | fg_mount --input --list "$FG_W/several/1.img"; fg_mount --list "$FG_W/several/1.img" < /dev/null; } | awk '{ printf "%s%s", s, $2; s = " " }')"
assert_eq "a wrong one opens nothing" "omg-mount: encrypted: That is not its password." "$(echo Größe 1 | fg_mount --input --list "$FG_W/several/1.img")"
gzip -dc "$FG_DISKS/apfs-time.pack.gz" > "$FG_W/time.pack"
mkdir "$FG_W/time"
"$FG_W/raid" unpack "$FG_W/time.pack" "$FG_W/time"
assert_eq "what Time Machine has made: both backups are the same as a Mac shows them" "" \
    "$("$FG_W/test" list "$FG_W/time/1.img" 2>&1 | tr -d '\r' | grep -v 'Spotlight\|^/Time Machine dir\|^/Time Machine/[-0-9]* dir' | LC_ALL=C sort | diff "$FG_DISKS/apfs-time.txt" - | head -8)"
assert_eq "they are where somebody looks for them" "The backups of Time Machine are in the folder Time Machine. 2026-12-29-172916/ 2026-12-29-172851/ 8893 numbers 4 one 18 numbers 5 four" \
    "$({ "$FG_W/test" notes "$FG_W/time/1.img" | tr -d '\r'; fg_mount --list "$FG_W/time/1.img" "Time Machine" | awk '{ print $2 }'
        for fg_when in 172851 172916; do fg_mount --list "$FG_W/time/1.img" "Time Machine/2026-12-29-$fg_when/Macintosh HD - Data/Users/runner/Documents/letters" | awk '{ print $1, $2 }'; done; } | tr '\n' ' ' | sed 's/ $//')"

# The first byte is wrong, so only the second copy of what is in front of the files is right.
cp "$FG_W/luks-2018.img" "$FG_W/luks-hurt.img"
printf X | dd of="$FG_W/luks-hurt.img" bs=1 conv=notrunc 2> /dev/null
assert_eq "LUKS2 with a damaged beginning" "$(fg_mount --list "$FG_W/ext2.img")" "$(echo größe | fg_mount --input --list "$FG_W/luks-hurt.img")"
# The disk is not encrypted, but the only volume on it is.
cp "$FG_W/nothing.img" "$FG_W/lvm-in.img"
fg_volume lvm-in luks-1 $FG_ROOT
assert_eq "--look asks nothing, however deep the question is" '{"kind":"luks","label":"","size":12582912,"free":0,"notes":[],"locked":true,"ways":["password"],"ids":[]}' \
    "$(within 20 "$FG_W/omg-mount" --look "$FG_W/lvm-in.img" 2>&1 < /dev/null | tr -d '\r')"
assert_eq "and the password opens that" "$(fg_mount --list "$FG_W/inline.img")" "$(echo größe | fg_mount --input --list "$FG_W/lvm-in.img")"
cp "$FG_W/bit-togo.img" "$FG_W/bit-begun.img"
printf '\x3b\x4d\xa8\x92\x80\xdd\x0e\x4d\x9e\x4e\xb1\xe3\x28\x4e\xae\xd8' | dd of="$FG_W/bit-begun.img" bs=1 seek=424 conv=notrunc 2> /dev/null
assert_eq "a stick that Windows is still encrypting" "omg-mount: not supported: Windows is not ready with encrypting this disk. Start it, and let it finish" "$(fg_mount --look "$FG_W/bit-begun.img")"
assert_eq "--look says what it is" '{"kind":"ext4","label":"Linux files"' "$(fg_mount --look "$FG_W/ext4.img" | cut -d, -f1,2)"
assert_eq "--list shows a directory" "             4  tiny" "$(fg_mount --list "$FG_W/ntfs.img" | grep ' tiny$')"
fg_mount --get "$FG_W/ntfs.img" packed/numbers "$FG_W/numbers"
assert_eq "--get copies a compressed file" "$(seq 15000 | cksum)" "$(cksum < "$FG_W/numbers")"
# Files that Windows Server 2025 has packed in the four ways of its own programs (tests/foreign/windows.ps1 -Packed).
gzip -dc "$FG_DISKS/packed.img.gz" > "$FG_W/packed.img"
assert_eq "an NTFS with files that Windows packed as its own programs: every file is the same" "" \
    "$("$FG_W/ntfs" tree "$FG_W/packed.img" 2>&1 | tr -d '\r' | grep -v '^/System Volume Information\|^/\$RECYCLE.BIN' | LC_ALL=C sort | diff "$FG_DISKS/packed.txt" - 2>&1 | head -8)"
assert_eq "all four ways are there" "4096: 8, 8192: 9, 16384: 9, 32768: 8" "$("$FG_W/ntfs" ways "$FG_W/packed.img" | tr -d '\r')"
assert_eq "pieces of such a file, in any order, are those of the whole" "the same" "$("$FG_W/test" pieces "$FG_W/packed.img" 1 3000 2>&1 | tr -d '\r')"
assert_eq "damage in one gives only errors" "only errors" "$("$FG_W/test" change "$FG_W/packed.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" 2>&1 | tr -d '\r')"
cp "$FG_W/packed.img" "$FG_W/packed-write.img"
assert_eq "such files are unpacked before they are changed" "300 changes, all is well" \
    "$("$FG_W/ntfs" random "$FG_W/packed-write.img" "${OMG_FOREIGN_SEED:-1}" 300 2>&1 | tail -1 | cut -d: -f1), $("$FG_W/ntfs" check "$FG_W/packed-write.img" 2>&1 | head -3 | tr -d '\r')"
cp "$FG_W/packed.img" "$FG_W/packed-write.img"
assert_eq "and damage there gives errors and nothing worse" "changes and errors" "$("$FG_W/ntfs" hurt "$FG_W/packed-write.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" 2>&1 | tr -d '\r')"
assert_eq "a piece that ends too early is noticed" "all pieces are right, and 0 that end too early give something else without an error" "$("$FG_W/test" cut "$FG_W/packed.img" 2>&1 | tr -d '\r')"
assert_eq "nor does it obey a name in an error" "omg-mount: there is no \\033[2J" "$(fg_mount --get "$FG_W/ntfs.img" $'\e[2J' "$FG_W/nothing")"
assert_eq "a name that is not there" "omg-mount: there is no a/nothing" "$(fg_mount --get "$FG_W/ntfs.img" a/nothing "$FG_W/nothing")"
echo "as before" > "$FG_W/copy"
for fg_what in packed short linux; do
    assert_eq "--get: $fg_what is no file" "omg-mount: $fg_what is no file" "$(fg_mount --get "$FG_W/$([ $fg_what = short ] && echo ext4 || echo ntfs).img" $fg_what "$FG_W/copy")"
done
assert_eq "then nothing has happened to the copy that was there" "as before" "$(cat "$FG_W/copy")"
fg_mount --get "$FG_W/ntfs.img" empty "$FG_W/copy"
assert_eq "--get copies an empty file" "0" "$(wc -c < "$FG_W/copy" | tr -d ' ')"
assert_eq "what the system says about files is not taken for damage" "1" "$(fg_mount --get "$FG_W/ntfs.img" tiny "$FG_W/nothing/x" | grep -c "^omg-mount: cannot open .*nothing/x")"
assert_eq "the name of a disk that is newer in the journal" '"label":"New name"' "$(fg_mount --look "$FG_W/crash.img" | cut -d, -f2)"
assert_eq "a terminal does not obey a name" "             0  \\033[2J\\012" "$(fg_mount --list "$FG_W/harm.img" | grep 2J)"
head -c 100000 /dev/zero > "$FG_W/zeros"
assert_eq "a disk that is none of these" "omg-mount: on $FG_W/zeros is nothing that omg-mount can read" "$(fg_mount --look "$FG_W/zeros")"
: > "$FG_W/empty"
assert_eq "an empty file" "omg-mount: on $FG_W/empty is nothing that omg-mount can read" "$(fg_mount --look "$FG_W/empty")"
assert_eq "an encrypted disk: --look says what opens it" '{"kind":"bitlocker","label":"Größe 1","size":'"$(wc -c < "$FG_W/bit-xts.img" | tr -d ' ')"',"free":0,"notes":[],"locked":true,"ways":["recovery","password","file"],"ids":["459F8573-55E7-F656-3FDE-8E0BA1BAA156"]}' \
    "$(fg_mount --look "$FG_W/bit-xts.img")"
assert_eq "one that is not locked yet is like any other" '{"kind":"ntfs","label":"Windows Daten"' "$(fg_mount --look "$FG_W/bit-open.img" | cut -d, -f1,2)"
assert_eq "the password from the input" "             4  tiny" "$(echo secret | fg_mount --input --list "$FG_W/bit-togo.img" | grep ' tiny$')"
assert_eq "a wrong one" "omg-mount: encrypted: That is not its password." "$(echo Secret | fg_mount --input --list "$FG_W/bit-togo.img" /)"
assert_eq "none" "omg-mount: encrypted: its recovery key or password is needed" "$(fg_mount --list "$FG_W/bit-xts.img" / < /dev/null)"
fg_mount --key "$FG_W/key.BEK" --get "$FG_W/bit-xts.img" packed/numbers "$FG_W/numbers"
assert_eq "--key takes a file" "$(seq 15000 | cksum)" "$(cksum < "$FG_W/numbers")"
assert_eq "a file with something else" "omg-mount: encrypted: That is no file with a key of BitLocker." "$(fg_mount --key "$FG_W/ntfs.img" --list "$FG_W/bit-xts.img" /)"
assert_eq "a file where a password is needed" "omg-mount: encrypted: no file with a key opens this disk" "$(fg_mount --key "$FG_W/key.BEK" --list "$FG_W/bit-togo.img" /)"
if [ "$(uname -s)" = Linux ]; then
    assert_eq "asked on the terminal" "This disk is encrypted with BitLocker: Größe 1.
Password: 
           512  a/" "$("$FG_W/test" typed secret "$FG_W/omg-mount" --list "$FG_W/bit-togo.img" / 2>&1 | head -3)"
    assert_eq "and asked again" "This disk is encrypted with BitLocker: Größe 1.
Its recovery key has 48 digits and the ID 459F8573-55E7-F656-3FDE-8E0BA1BAA156.
Microsoft may have it for you: https://aka.ms/myrecoverykey
Recovery key: 
There is a slip in group 1 of the recovery key, 363771.
Recovery key: 
There is a slip in group 1 of the recovery key, 363771.
Recovery key: 
omg-mount: encrypted: There is a slip in group 1 of the recovery key, 363771.
exit 2" "$("$FG_W/test" typed "${FG_KEY/363770/363771}" "$FG_W/omg-mount" --list "$FG_W/bit-4k.img" / 2>&1)"
fi
head -c 3000000 "$FG_W/ntfs.img" > "$FG_W/cut"
assert_eq "a disk of which the end is missing" "omg-mount: damaged: it is larger than the disk" "$(fg_mount --look "$FG_W/cut")"

# --- damage and nonsense: errors, nothing else, and soon ---

for fg_name in $FG_ALL bit-open; do
    "$FG_W/test" change "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/$fg_name.changed" 2>&1 &
done
wait
for fg_name in $FG_ALL bit-open; do
    assert_eq "$fg_name: a damaged disk gives only errors" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.changed")"
done
for fg_name in btrfs btrfs-old btrfs-crash; do
    "$FG_W/test" nodes "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/$fg_name.nodes" 2>&1 &
done
wait
for fg_name in btrfs btrfs-old btrfs-crash; do
    assert_eq "$fg_name: wrong trees with sums that are right" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.nodes")"
done
for fg_name in xfs xfs-crash; do
    "$FG_W/test" sums "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/$fg_name.sums" 2>&1 &
done
wait
for fg_name in xfs xfs-crash; do
    assert_eq "$fg_name: wrong inodes, directories and a wrong log with sums that are right" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.sums")"
done
for fg_name in apfs apfs-crash; do
    "$FG_W/test" apfs "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/$fg_name.sums" 2>&1 &
done
wait
for fg_name in apfs apfs-crash; do
    assert_eq "$fg_name: wrong trees with sums that are right" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.sums")"
done
for fg_name in ext4 btrfs xfs apfs hfs ntfs fat32 exfat; do "$FG_W/test" ask "$FG_W/$fg_name.img" 1 20000 > "$FG_W/$fg_name.asked" 2>&1 & done
wait
for fg_name in ext4 btrfs xfs apfs hfs ntfs fat32 exfat; do
    assert_eq "$fg_name: questions with nonsense in them" "answers and errors" "$(tr -d '\r' < "$FG_W/$fg_name.asked")"
done

# What is written inside of BitLocker is encrypted as another program does it.
for fg_way in "32768 512" "32769 4096" "32770 512" "32771 512" "32772 512" "32773 4096"; do
    "$FG_W/lock" changes $fg_way "$((1 + ${OMG_FOREIGN_SEED:-0}))" 100 > "$FG_W/way-${fg_way% *}.said" 2>&1 &
done
wait
for fg_way in 32768 32769 32770 32771 32772 32773; do
    assert_eq "BitLocker, way $fg_way: what is written is encrypted like the rest" "every byte is the same
damaged: something is where only BitLocker may write
damaged: something is where only BitLocker may write" "$(tr -d '\r' < "$FG_W/way-$fg_way.said")"
done
assert_eq "and nothing is written when Windows is not finished with it" "as it is: can be changed
being decrypted: only to be read
only a part is encrypted: only to be read
another copy says something else: only to be read
the third copy is damaged: only to be read" "$("$FG_W/lock" unsettled 2>&1 | tr -d '\r')"

# --- writing to an NTFS ---

# Changes at random, and after every 50 a look at all files and at the disk itself. Windows has
# encrypted the last one, and not locked it.
"$FG_W/lock" "$FG_W/ntfs.img" "$FG_W/random-5.img" 32772 512 open
for fg_seed in 1 2 3 4 5; do
    [ "$fg_seed" = 5 ] || cp "$FG_W/ntfs.img" "$FG_W/random-$fg_seed.img"
    "$FG_W/ntfs" random "$FG_W/random-$fg_seed.img$([ "$fg_seed" != 5 ] || echo '#')" $((fg_seed + ${OMG_FOREIGN_SEED:-0} * 100)) 400 > "$FG_W/random-$fg_seed.said" 2>&1 &
done
"$FG_W/ntfs" hurt "$FG_W/ntfs.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/hurt.said" 2>&1 &
wait
for fg_seed in 1 2 3 4 5; do
    assert_eq "an NTFS after 400 random changes ($fg_seed)" "400 changes" "$(tr -d '\r' < "$FG_W/random-$fg_seed.said" | sed '1s/^\(400 changes\): .*/\1/' | head -20)"
done
assert_eq "changing damaged ones gives errors and nothing worse" "changes and errors" "$(tr -d '\r' < "$FG_W/hurt.said")"
if command -v ntfsfix > /dev/null; then
    assert_eq "ntfs-3g finds nothing wrong with one, either" "0" "$(ntfsfix -n "$FG_W/random-1.img" > /dev/null 2>&1; echo $?)"
fi
# Windows itself looks at some, and changes them, too. That needs an administrator and a letter for
# the disk, so only machines of CI do it.
if [ -n "$OMG_WINDOWS" ] && [ -n "${CI:-}" ]; then
    mkdir "$FG_W/windows"
    fg_said=$(pwsh -NoProfile -File tests/foreign/windows.ps1 "$(cygpath -w "$FG_W/ntfs")" "$(cygpath -w "$FG_W/windows")" 3 300 2>&1 | tr -d '\r')
    assert_eq "chkdsk of Windows finds nothing wrong, and Windows goes on with what we have made" "wrong: 0" "$(tail -1 <<< "$fg_said")"
    [ "$(tail -1 <<< "$fg_said")" = "wrong: 0" ] || echo "$fg_said" | head -100
    mkdir "$FG_W/windows-locked"
    fg_said=$(pwsh -NoProfile -File tests/foreign/windows.ps1 "$(cygpath -w "$FG_W/ntfs")" "$(cygpath -w "$FG_W/windows-locked")" 1 300 -Locked 2>&1 | tr -d '\r')
    assert_eq "nor on disks that Windows has encrypted with BitLocker" "wrong: 0" "$(tail -1 <<< "$fg_said")"
    [ "$(tail -1 <<< "$fg_said")" = "wrong: 0" ] || echo "$fg_said" | head -100
fi

# --- writing to an ext4, ext3 or ext2 ---

# What Linux has made, one of them with a journal that has to be finished first, and where there is a mke2fs
# disks of many other kinds. e2fsck says after every 50 changes whether anything is wrong with one.
fg_made=""
for fg_name in ext4 inline ext2 crash; do
    cp "$FG_W/$fg_name.img" "$FG_W/made-$fg_name.img"
    fg_made="$fg_made $fg_name"
done
if command -v mke2fs > /dev/null && command -v e2fsck > /dev/null; then
    while read -r fg_name fg_size fg_options; do
        # shellcheck disable=SC2086
        mke2fs -q -F $fg_options "$FG_W/made-$fg_name.img" "$fg_size" > /dev/null 2>&1 && fg_made="$fg_made $fg_name"
    done << 'END'
small-blocks 14M -t ext4 -b 1024
no-sums 12M -t ext4 -b 1024 -O ^metadata_csum,^64bit
no-journal 16M -t ext4 -O ^has_journal
ext3 14M -t ext3 -b 1024 -I 128
oldest 8M -t ext2 -b 1024 -r 0 -O none
many-groups 40M -t ext4 -b 1024 -g 1024 -E lazy_itable_init=1
other-places 40M -t ext4 -O meta_bg,^resize_inode
no-indexes 14M -t ext4 -O ^dir_index
nearly-full 5M -t ext4 -b 1024 -N 300
END
fi
fg_nr=0
for fg_name in $fg_made; do
    fg_nr=$((fg_nr + 1))
    "$FG_W/ext" random "$FG_W/made-$fg_name.img" $((fg_nr + ${OMG_FOREIGN_SEED:-0} * 100)) 300 > "$FG_W/made-$fg_name.said" 2>&1 &
    [ $((fg_nr % 4)) != 0 ] || wait
done
wait
for fg_name in $fg_made; do
    assert_eq "ext4, $fg_name: well after 300 random changes" "300 changes" "$(tr -d '\r' < "$FG_W/made-$fg_name.said" | sed '1s/^\(300 changes\): .*/\1/' | head -20)"
done
if [ "$fg_nr" -gt 4 ]; then
    # The power fails somewhere: what was written last arrives in part, or not at all.
    for fg_pair in "1 -t ext4" "2 -t ext4 -b 1024 -O ^metadata_csum" "3 -t ext3 -b 1024" "4 -t ext2"; do
        fg_name=power-${fg_pair%% *}
        # shellcheck disable=SC2086
        mke2fs -q -F ${fg_pair#* } "$FG_W/$fg_name.img" 12M > /dev/null 2>&1
        "$FG_W/ext" crash "$FG_W/$fg_name.img" "$((${fg_pair%% *} + ${OMG_FOREIGN_SEED:-0} * 100))" 80 20 > "$FG_W/$fg_name.said" 2>&1 &
    done
    wait
    for fg_nr in 1 2 3 4; do
        assert_eq "the power fails 20 times: a disk is as before or after a change ($fg_nr)" "20 times without power" "$(sed 's/^.*commits: \(20 times without power\), .*/\1/' "$FG_W/power-$fg_nr.said" | head -20)"
    done
fi
for fg_name in ext4 ext2; do "$FG_W/ext" hurt "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-200}" > "$FG_W/hurt-$fg_name.said" 2>&1 & done
wait
for fg_name in ext4 ext2; do assert_eq "$fg_name: changing damaged ones gives errors and nothing worse" "changes and errors" "$(tr -d '\r' < "$FG_W/hurt-$fg_name.said")"; done

# --- as ordinary files, through the real Linux ---

# As root where that is to be had: here, or on a machine of CI's.
fg_root=no
[ "$(id -u)" != 0 ] || fg_root=""
if [ "$fg_root" = no ] && [ -n "${CI:-}" ] && sudo -n true 2> /dev/null; then fg_root="sudo -n"; fi
if [ "$fg_root" = no ] || [ "$(uname -s)" != Linux ] || ! $fg_root test -c /dev/fuse || ! grep -qw fuse /proc/filesystems; then
    echo "  (skipped: mounting them needs root and FUSE on Linux)"
    return 0
fi
fg_dir=$(mktemp -d /tmp/omg-foreign.XXXXXX)
chmod 755 "$fg_dir"
# Nothing is mounted there, and the program that read disk $1 has ended.
fg_gone() {
    ! grep -q " $fg_dir " /proc/mounts || return 1
    for _ in $(seq 50); do
        pgrep -f -- "--serve $1" > /dev/null || return 0
        sleep 0.1
    done
    return 1
}

for fg_name in ext4 crash btrfs btrfs-crash xfs-crash apfs hfs-crash asleep; do
    fg_said=$($fg_root "$FG_W/omg-mount" "$FG_W/$fg_name.img" "$fg_dir" 2>&1)
    assert_eq "$fg_name is mounted" "$([ "$fg_name" = asleep ] && echo "Windows is only asleep" || :)" "${fg_said%%,*}"
    # Links of Windows are where the disk is. The kernel counts the length of a link itself.
    assert_eq "$fg_name: every file is the same through the kernel" "" \
        "$($fg_root "$FG_W/test" tree "$fg_dir" 2>&1 | sed "s| $fg_dir/| /|" | diff <("$FG_W/test" kernel "$FG_DISKS/$fg_name.txt") - | head -8)"
    if [ "$fg_name" = ext4 ]; then
        assert_eq "nobody can write there" "1" "$($fg_root touch "$fg_dir/new" 2>&1 | grep -ci 'read-only')"
        assert_eq "the part that reads the disk has no rights" "65534 65534" \
            "$(pgrep -f -- "--serve $FG_W/$fg_name.img" | head -1 | xargs -I{} awk '/^(Uid|Gid):/ {printf "%s%s", s, $2; s=" "}' /proc/{}/status)"
    fi
    $fg_root umount "$fg_dir"
    if fg_gone "$FG_W/$fg_name.img"; then
        pass "$fg_name: after umount nothing of it goes on"
    else
        fail "$fg_name: after umount nothing of it goes on"
    fi
done

$fg_root "$FG_W/omg-mount" --owner 12345:77 "$FG_W/ext4.img" "$fg_dir"
assert_eq "--owner: everything is theirs, to be read" "12345:77 400 12345:77 500" \
    "$($fg_root stat -c '%u:%g %a' "$fg_dir/a/hello.txt" "$fg_dir/a" | tr '\n' ' ' | sed 's/ $//')"
assert_eq "another user sees nothing" "no" "$($fg_root setpriv --reuid 23456 --regid 23456 --clear-groups cat "$fg_dir/tiny" 2> /dev/null || echo no)"
# The program is killed: whoever reads gets an error, and does not wait.
$fg_root pkill -9 -f -- "--serve $FG_W/ext4.img"
assert_eq "when the program dies, reading gives an error" "1" \
    "$($fg_root timeout 10 cat "$fg_dir/a/numbers" 2>&1 | grep -ci 'not connected')"
$fg_root umount "$fg_dir"

# The end of a disk goes away while it is mounted, as when a stick is pulled out.
cp "$FG_W/ext4.img" "$FG_W/cut.img"
$fg_root "$FG_W/omg-mount" "$FG_W/cut.img" "$fg_dir"
: > "$FG_W/cut.img"
$fg_root cat "$fg_dir/a/numbers" "$fg_dir/a/short" "$fg_dir/tiny" > /dev/null 2>&1
assert_eq "when the disk is gone, the program is still there" "1" "$($fg_root cat "$fg_dir/a/numbers" 2>&1 | grep -ci 'input/output')"
$fg_root umount "$fg_dir"

# The kernel does not take a link as long as this one. The others are there all the same.
$fg_root "$FG_W/omg-mount" "$FG_W/harm.img" "$fg_dir"
$fg_root readlink "$fg_dir/long" > /dev/null
assert_eq "a link that is too long harms nobody else" "tiny" "$($fg_root cat "$fg_dir/tiny" 2>&1)"
$fg_root umount "$fg_dir"

# An NTFS that can be written to.
cp "$FG_W/ntfs.img" "$FG_W/write.img"
assert_eq "--write: nothing has to be said" "" "$($fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" "$fg_dir" 2>&1)"
assert_eq "one that is written to cannot be mounted a second time" "omg-mount: This disk is in use already." "$($fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" /mnt 2>&1)"
$fg_root cp -r tools/os/foreign "$fg_dir/ours"
assert_eq "files are the same when they are read again" "" "$($fg_root diff -r tools/os/foreign "$fg_dir/ours" 2>&1 | head -5)"
$fg_root mv "$fg_dir/ours/README.md" "$fg_dir/ours/readme.md"
$fg_root chmod a-w "$fg_dir/ours/readme.md"
$fg_root touch -d "2001-02-03 04:05:06.789 UTC" "$fg_dir/ours/readme.md"
assert_eq "a name in other letters, its time, and that nobody may write to it" "981173106 444" "$($fg_root stat -c '%Y %a' "$fg_dir/ours/readme.md")"
# A name of more than 255 bytes. The kernel of Linux lets us make one.
fg_long=$(printf '漢%.0s' $(seq 100))
$fg_root mkdir "$fg_dir/long"
$fg_root sh -c "echo one > '$fg_dir/long/$fg_long.txt'; echo two > '$fg_dir/long/$fg_long.text'"
fg_short=$(cd "$fg_dir/long" && $fg_root ls | tr -d 漢 | tr '\n' ' ')
assert_eq "names that are too long for a kernel are cut, and say so" "~3ca5024b.text ~5f56ca41.txt " "$fg_short"
assert_eq "what is cut can be read, replaced, moved and removed" "one three two gone" "$($fg_root sh -c "cd '$fg_dir/long' &&
    cat *.txt && echo three > new && mv new *.txt && cat *.txt && mv *.text .. && cat ../*.text && rm ../*.text && ls ../*.text 2> /dev/null || echo gone" | tr '\n' ' ' | sed 's/ $//')"
# (the commands of Ubuntu 26.04 say "Permission denied" and "Invalid input" of the same two answers)
assert_eq "what cannot be done there" "1 1 1" "$(for fg_what in "ln -s x $fg_dir/link" "chown 1:1 $fg_dir/ours" "touch $fg_dir/a:b"; do $fg_root $fg_what 2>&1 | grep -c "not permitted\|Invalid argument\|Permission denied\|Invalid input"; done | tr '\n' ' ' | sed 's/ $//')"
if fg_calls=$(cat tests/fixtures/os/rawlib.omg <(tail -n +2 tests/folders/calls.omg)) && [ "$(uname -m)" = x86_64 ]; then
    echo "$fg_calls" > "$FG_W/calls.omg"
    "$OMG_NATIVE" --build --raw "$FG_W/calls.omg" "$FG_W/calls" > /dev/null 2>&1
    mkdir "$FG_W/calls.d"
    $fg_root mkdir "$fg_dir/calls"
    assert_eq "random calls give the same as on an ordinary disk" "" \
        "$(diff <(cd "$FG_W/calls.d" && "$FG_W/calls" 11 4000 simple 2>&1) <($fg_root sh -c "cd $fg_dir/calls && $FG_W/calls 11 4000 simple" 2>&1) | head -6)"
fi
$fg_root umount "$fg_dir"
fg_gone "$FG_W/write.img"
assert_eq "and afterwards nothing is wrong with the disk" "all is well" "$("$FG_W/ntfs" check "$FG_W/write.img")"
assert_eq "and what was cut has all of its name there" "             6  $fg_long.txt" "$(fg_mount --list "$FG_W/write.img" long)"
# One whose files are there already, only to be read.
$fg_root "$FG_W/omg-mount" --owner 12345:77 "$FG_W/write.img" "$fg_dir"
$fg_root tail -f "$fg_dir/tiny" > /dev/null 2>&1 &
fg_tail=$!
until $fg_root ls -l /proc/[0-9]*/fd 2> /dev/null | grep -q "$fg_dir/tiny"; do sleep 0.1; done
assert_eq "--write: not while a program uses its files" "omg-mount: Something still uses its files. 12345:77 400" \
    "$($fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" 2>&1) $($fg_root stat -c '%u:%g %a' "$fg_dir/tiny")"
$fg_root pkill -f -- "tail -f $fg_dir/tiny"
wait "$fg_tail" 2> /dev/null
assert_eq "then in the same directory, for the same user" " 12345:77 600 over" \
    "$($fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" 2>&1) $($fg_root stat -c '%u:%g %a' "$fg_dir/tiny") $($fg_root sh -c "echo over > $fg_dir/over; cat $fg_dir/over")"
$fg_root umount "$fg_dir"
fg_gone "$FG_W/write.img"
assert_eq "nothing is wrong with it" "all is well" "$("$FG_W/ntfs" check "$FG_W/write.img")"
# One that cannot be changed stays as it was.
$fg_root "$FG_W/omg-mount" "$FG_W/btrfs.img" "$fg_dir"
assert_eq "nor one with btrfs" "omg-mount: Files on this disk can only be read here. tiny" "$($fg_root "$FG_W/omg-mount" --write "$FG_W/btrfs.img" 2>&1) $($fg_root cat "$fg_dir/root/tiny")"
$fg_root umount "$fg_dir"
# Files on several disks, which somebody has to name when they are in files.
"$FG_W/raid" unpack "$FG_W/raid5.pack" "$FG_W"
fg_with="--with $FG_W/4.img --with $FG_W/2.img"
# shellcheck disable=SC2086
assert_eq "a btrfs on four disks, one of them is missing" "Only 3 of the 4 disks of this btrfs are here. What is only on the others cannot be read." \
    "$($fg_root "$FG_W/omg-mount" $fg_with "$FG_W/3.img" "$fg_dir" 2>&1)"
assert_eq "every file is the same through the kernel" "" \
    "$($fg_root "$FG_W/test" tree "$fg_dir" 2>&1 | diff "$FG_DISKS/btrfs-raid5.txt" - | head -8)"
$fg_root umount "$fg_dir"
# shellcheck disable=SC2086
assert_eq "without mounting, and what does not belong together" "6  tiny
omg-mount: $FG_W/btrfs.img has nothing of the files on $FG_W/3.img
omg-mount: the files on $FG_W/btrfs.img are all on this disk
omg-mount: not supported: this is on another disk of this btrfs, or on several of them" \
    "$($fg_root "$FG_W/omg-mount" --list $fg_with "$FG_W/3.img" /a 2>&1 | sed -n 's/^ *//; /tiny/p'
    $fg_root "$FG_W/omg-mount" --list --with "$FG_W/btrfs.img" "$FG_W/3.img" 2>&1
    $fg_root "$FG_W/omg-mount" --list --with "$FG_W/3.img" "$FG_W/btrfs.img" 2>&1
    $fg_root "$FG_W/omg-mount" --list "$FG_W/3.img" 2>&1)"
# As devices they are found.
fg_loops=()
for fg_nr in 1 2 3 4; do
    fg_loop=$($fg_root losetup -f --show "$FG_W/$fg_nr.img" 2> /dev/null) || break
    fg_loops+=("$fg_loop")
done
if [ "${#fg_loops[@]}" = 4 ]; then
    assert_eq "the other disks are found" "0" "$($fg_root "$FG_W/omg-mount" "${fg_loops[1]}" "$fg_dir" 2>&1; $fg_root "$FG_W/test" tree "$fg_dir" 2>&1 | diff "$FG_DISKS/btrfs-raid5.txt" - | grep -c '^[<>]')"
    $fg_root umount "$fg_dir"
    fg_gone "${fg_loops[1]}"
else
    echo "  (skipped: finding the other disks needs loop devices)"
fi
for fg_loop in "${fg_loops[@]}"; do $fg_root losetup -d "$fg_loop"; done
# One that is encrypted needs its key again, and with a wrong one it stays as it was.
"$FG_W/lock" "$FG_W/ntfs.img" "$FG_W/bit-write.img" 32772 512 password=hello "file=$FG_W/write.BEK"
$fg_root "$FG_W/omg-mount" --key "$FG_W/write.BEK" "$FG_W/bit-write.img" "$fg_dir"
assert_eq "one that Windows has encrypted needs its key" "omg-mount: encrypted: That is not its password. tiny" \
    "$(echo nonsense | $fg_root "$FG_W/omg-mount" --write --input "$FG_W/bit-write.img" "$fg_dir" 2>&1) $($fg_root cat "$fg_dir/tiny")"
assert_eq "then it can be changed as well, whatever the path to it" " changed" \
    "$(cd "$FG_W" && $fg_root ./omg-mount --write --key write.BEK bit-write.img "$fg_dir" 2>&1) $($fg_root sh -c "echo changed > $fg_dir/changed; cat $fg_dir/changed")"
$fg_root umount "$fg_dir"
fg_gone "bit-write.img"
assert_eq "and nothing is wrong with it" "all is well changed" \
    "$("$FG_W/ntfs" check "$FG_W/bit-write.img#hello") $("$FG_W/omg-mount" --key "$FG_W/write.BEK" --get "$FG_W/bit-write.img" /changed "$FG_W/changed" 2>&1; cat "$FG_W/changed")"
# As after a power cut: the mark that it is being changed stays, and only Windows can look at it.
$fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" "$fg_dir"
$fg_root sh -c "echo cut > $fg_dir/cut"
$fg_root pkill -9 -f -- "--serve $FG_W/write.img"
$fg_root umount "$fg_dir"
assert_eq "after a power cut it is only read" "This disk was pulled out while something was written to it. Its latest files can be damaged.
Windows has to check this disk before something can be changed on it. Attach it to a computer with Windows once.
cut
1" "$($fg_root "$FG_W/omg-mount" --write "$FG_W/write.img" "$fg_dir" 2>&1; $fg_root cat "$fg_dir/cut"; $fg_root touch "$fg_dir/new" 2>&1 | grep -ci read-only)"
$fg_root umount "$fg_dir"
# Whoever switches the computer off ends all programs first.
cp "$FG_W/ntfs.img" "$FG_W/ended.img"
$fg_root "$FG_W/omg-mount" --write "$FG_W/ended.img" "$fg_dir"
$fg_root sh -c "echo end > $fg_dir/end"
$fg_root pkill -f -- "--serve $FG_W/ended.img"
$fg_root umount "$fg_dir"
fg_gone "$FG_W/ended.img"
assert_eq "when the program is told to end, it leaves all in order" "all is well" "$("$FG_W/ntfs" check "$FG_W/ended.img")"
for fg_pair in "asleep Windows is only asleep" "btrfs Files on this disk can only be read here."; do
    read -r fg_name fg_text <<< "$fg_pair"
    fg_said=$($fg_root "$FG_W/omg-mount" --write "$FG_W/$fg_name.img" "$fg_dir" 2>&1)
    assert_eq "$fg_name is only read, and it says why" "$fg_text 1" "${fg_said%%,*} $($fg_root touch "$fg_dir/new" 2>&1 | grep -ci read-only)"
    $fg_root umount "$fg_dir"
done
# A disk, and not a file with one: Linux waits until all is written, and nobody else can mount it.
cp "$FG_W/ntfs.img" "$FG_W/loop.img"
if fg_loop=$($fg_root losetup -f --show "$FG_W/loop.img" 2> /dev/null); then
    $fg_root "$FG_W/omg-mount" --write "$fg_loop" "$fg_dir"
    $fg_root cp -r tools/os/foreign "$fg_dir/ours"
    $fg_root umount "$fg_dir"
    cp "$FG_W/loop.img" "$FG_W/loop-after.img"
    assert_eq "umount of a disk comes back when all is written" "all is well" "$("$FG_W/ntfs" check "$FG_W/loop-after.img")"
    $fg_root losetup -d "$fg_loop"
fi

# Disks of Linux: whose files they are, links, and nothing wrong with them for e2fsck.
fg_check() {
    cp "$FG_W/$1" "$FG_W/checked.img"
    command -v e2fsck > /dev/null || { echo well; return; }
    e2fsck -fn "$FG_W/checked.img" > "$FG_W/checked.said" 2>&1 && echo well || head -8 "$FG_W/checked.said"
}
for fg_name in ext4 inline ext2; do
    cp "$FG_W/$fg_name.img" "$FG_W/w-$fg_name.img"
    # First to be read, and then the next program takes it over.
    $fg_root "$FG_W/omg-mount" "$FG_W/w-$fg_name.img" "$fg_dir"
    assert_eq "$fg_name with --write: nothing has to be said" "" "$($fg_root "$FG_W/omg-mount" --write "$FG_W/w-$fg_name.img" 2>&1)"
    # In a place of their own, so that both count from nothing.
    $fg_root rm -rf "$FG_W/plain.d"
    mkdir "$FG_W/plain.d"
    $fg_root mkdir "$fg_dir/calls"
    if [ -x "$FG_W/calls" ]; then
        # A directory of the oldest kind does not say what its names are, so what is counted with them differs.
        fg_all=""
        [ "$fg_name" != ext2 ] || fg_all='s/\( list .* names\) .*/\1/'
        assert_eq "$fg_name: random calls give the same as on an ordinary disk" "" \
            "$(diff <($fg_root sh -c "cd $FG_W/plain.d && $FG_W/calls 21 4000" 2>&1 | sed "$fg_all") <($fg_root sh -c "cd $fg_dir/calls && $FG_W/calls 21 4000" 2>&1 | sed "$fg_all") | head -6)"
    fi
    $fg_root cp -a tools/os/foreign "$fg_dir/ours"
    $fg_root chown -R 0:0 "$fg_dir/ours"          # they may be anybody's here
    $fg_root sh -c "cd $fg_dir/ours && ln -s README.md link && ln README.md second && chown 12:34 mount.omg && chown -h 5:6 link && chmod 4751 mount.omg && mkdir theirs && chown 23456:23456 theirs"
    assert_eq "$fg_name: owners, permissions and links" "12:34 4751 1 5:6 777 1 README.md 2 same" \
        "$($fg_root sh -c "cd $fg_dir/ours; stat -c '%u:%g %a %h' mount.omg link; readlink link; stat -c %h second; cmp second README.md && echo same" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "$fg_name: what others make is theirs, and only where they may" "23456:23456 no" \
        "$($fg_root setpriv --reuid 23456 --regid 23456 --clear-groups sh -c "echo x > $fg_dir/ours/theirs/file; echo x 2> /dev/null > $fg_dir/ours/mount.omg" 2> /dev/null; echo "$($fg_root stat -c '%u:%g' "$fg_dir/ours/theirs/file") $($fg_root grep -qx x "$fg_dir/ours/mount.omg" && echo yes || echo no)")"
    $fg_root umount "$fg_dir"
    fg_gone "$FG_W/w-$fg_name.img"
    assert_eq "$fg_name: nothing is wrong with it" "well" "$(fg_check "w-$fg_name.img")"
    # As one user's own, in the desktop: what is new belongs to whom its directory belongs.
    $fg_root "$FG_W/omg-mount" --write --owner 12345:77 "$FG_W/w-$fg_name.img" "$fg_dir"
    fg_said=$($fg_root setpriv --reuid 12345 --regid 77 --clear-groups sh -c "cd $fg_dir/ours; echo a > theirs/b; echo a > c; echo more >> theirs/file; chown 1:1 c 2> /dev/null || echo not chown; mv c theirs/d; rm second; stat -c '%u:%g %a' theirs/b" 2>&1)
    assert_eq "$fg_name with --owner: all is theirs" "not chown|12345:77 600" "$(echo "$fg_said" | tr '\n' '|' | sed 's/|$//')"
    # The power fails: what the program has not finished is finished the next time.
    # By dd: the sync of Ubuntu 26.04 does not ask for the one file.
    $fg_root dd if=/dev/null of="$fg_dir/ours/theirs/b" conv=notrunc,fsync 2> /dev/null
    $fg_root pkill -9 -f -- "--serve $FG_W/w-$fg_name.img"
    $fg_root umount "$fg_dir"
    fg_gone "$FG_W/w-$fg_name.img"
    $fg_root "$FG_W/omg-mount" --write "$FG_W/w-$fg_name.img" "$fg_dir" > /dev/null 2>&1
    assert_eq "$fg_name: and on the disk it is whose the directory is" "23456:23456 0:0 x|more" \
        "$($fg_root stat -c '%u:%g' "$fg_dir/ours/theirs/b" "$fg_dir/ours/theirs/d" 2>&1 | tr '\n' ' ')$($fg_root cat "$fg_dir/ours/theirs/file" | tr '\n' '|' | sed 's/|$//')"
    $fg_root umount "$fg_dir"
    fg_gone "$FG_W/w-$fg_name.img"
    assert_eq "$fg_name: still nothing is wrong with it" "well" "$(fg_check "w-$fg_name.img")"
done
$fg_root rm -rf "$FG_W/plain.d"
# One that Linux has not closed: its journal is finished with the first change.
cp "$FG_W/crash.img" "$FG_W/w-crash.img"
$fg_root "$FG_W/omg-mount" --write "$FG_W/w-crash.img" "$fg_dir" 2> /dev/null
$fg_root sh -c "echo new > $fg_dir/new-one"
$fg_root umount "$fg_dir"
fg_gone "$FG_W/w-crash.img"
assert_eq "one that Linux has not closed is finished, then changed" "well new" "$(fg_check w-crash.img) $("$FG_W/omg-mount" --get "$FG_W/w-crash.img" /new-one "$FG_W/new-one" 2>&1; cat "$FG_W/new-one")"

# What the kernel of OMG OS has to do as Linux does it: tests/os-boot.sh has the other half.
# They are x86-64 programs.
if [ "$(uname -m)" = x86_64 ]; then
    for fg_p in ufuse ufwrite; do
        { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$fg_p.omg"; } > "$FG_W/$fg_p.omg"
        "$OMG_NATIVE" --build --raw "$FG_W/$fg_p.omg" "$FG_W/$fg_p" > /dev/null 2>&1
        mkdir "$FG_W/$fg_p.d"
        assert_eq "files of a program, on Linux ($fg_p)" "" \
            "$(cd "$FG_W/$fg_p.d" && $fg_root timeout 60 "$FG_W/$fg_p" 2>&1 | diff "$REPO_ROOT/tests/fixtures/os/$fg_p.out" - | head -8)"
    done
fi

# Two volumes of LVM. What is in different ones can have the same number there, but not here.
$fg_root "$FG_W/omg-mount" "$FG_W/lvm.img" "$fg_dir"
for fg_pair in "root ext4" "home inline"; do
    read -r fg_name fg_image <<< "$fg_pair"
    assert_eq "LVM: every file of $fg_name is the same through the kernel" "" "$($fg_root "$FG_W/test" tree "$fg_dir/$fg_name" 2>&1 | diff "$FG_DISKS/$fg_image.txt" - | head -8)"
done
assert_eq "no two files have the same number" "" "$($fg_root find "$fg_dir" -type d -printf '%i\n' | sort | uniq -d | head -3)"
# Both changed at once.
assert_eq "volumes of LVM with --write: nothing has to be said" "" "$($fg_root "$FG_W/omg-mount" --write "$FG_W/lvm.img" 2>&1)"
$fg_root sh -c "cp -r tools/os/foreign $fg_dir/root/ours & cp -r tools/os/foreign $fg_dir/home/ours & wait"
assert_eq "files are the same in both" "" "$($fg_root diff -r tools/os/foreign "$fg_dir/root/ours" 2>&1 | head -3)$($fg_root diff -r tools/os/foreign "$fg_dir/home/ours" 2>&1 | head -3)"
assert_eq "they are two disks, and their names stay" "1 1 1" \
    "$(for fg_what in "ln $fg_dir/root/ours/README.md $fg_dir/home/README.md" "mv $fg_dir/home $fg_dir/other" "mkdir $fg_dir/new"; do $fg_root $fg_what 2>&1 | grep -c "Invalid cross-device link\|not permitted\|ermission denied"; done | tr '\n' ' ' | sed 's/ $//')"
$fg_root umount "$fg_dir"
fg_gone "$FG_W/lvm.img"
for fg_pair in "root $FG_ROOT" "home 8 9 10 11 15 16"; do
    fg_i=0
    rm -f "$FG_W/volume.img"
    for fg_name in ${fg_pair#* }; do
        dd if="$FG_W/lvm.img" of="$FG_W/volume.img" bs=1M count=1 skip=$((fg_name + 1)) seek=$fg_i conv=notrunc 2> /dev/null
        fg_i=$((fg_i + 1))
    done
    assert_eq "LVM: nothing is wrong with ${fg_pair%% *}" "well" "$(fg_check volume.img)"
done

# An encrypted one. The password is in nobody's arguments, and nowhere else in /proc.
echo secret | $fg_root "$FG_W/omg-mount" --input "$FG_W/bit-togo.img" "$fg_dir"
assert_eq "an encrypted stick is mounted" "" "$($fg_root "$FG_W/test" tree "$fg_dir" 2>&1 | diff "$FG_DISKS/exfat.txt" - | head -8)"
assert_eq "its password is not to be seen" "0" "$(pgrep -f -- "--serve $FG_W/bit-togo.img" | while read -r p; do $fg_root cat "/proc/$p/cmdline" "/proc/$p/environ"; done | grep -c secret)"
$fg_root umount "$fg_dir"

# From a place where nobody else may go, and through the C back end.
mkdir -m 700 "$FG_W/closed"
cp "$FG_W/omg-mount" "$FG_W/closed/omg-mount"
if [ -n "$(omg_c_compiler)" ]; then
    # Without the best code there is, which takes the C compiler a minute.
    "$OMG_NATIVE" --emit-c tools/os/foreign/mount.omg "$FG_W/mount.c" > /dev/null 2>&1 &&
        "$(omg_c_compiler)" -O0 -w "$FG_W/mount.c" -o "$FG_W/closed/through-c" -lm -ldl
fi
for fg_name in omg-mount through-c; do
    [ -x "$FG_W/closed/$fg_name" ] || continue
    $fg_root "$FG_W/closed/$fg_name" "$FG_W/ntfs.img" "$fg_dir"
    assert_eq "$fg_name in a closed directory" "tiny" "$($fg_root cat "$fg_dir/tiny" 2>&1)"
    $fg_root umount "$fg_dir" 2> /dev/null
done
rmdir "$fg_dir"
