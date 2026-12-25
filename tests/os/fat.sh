#!/usr/bin/env bash
# The FAT code of OMG OS as a Linux program (tests/os/fat.omg) against what Linux
# has for FAT: mkfs.fat makes the disks, fsck.fat says whether they are in order,
# and mcopy whether the same is on them. For exFAT these are mkfs.exfat, fsck.exfat
# and The Sleuth Kit. Called by tests/os.sh.
#
#   fat.sh <program> <directory for the images>
#
# Those with "4k" in their name are for disks with sectors of 4096 bytes, which <program>
# goes by.
#
# Prints "ok <what>" for each part, or what was wrong.

FAT=$1
W=$2
HERE=$(cd "$(dirname "$0")" && pwd)
OMG_NATIVE=${OMG_NATIVE:-"$HERE/../../bin/omg"}
export FAT W HERE OMG_NATIVE LC_ALL=C.UTF-8 MTOOLS_SKIP_CHECK=1 PATH="$PATH:/usr/sbin:/sbin"
# shellcheck source=tests/os/exfat.sh
. "$HERE/exfat.sh"
mkdir -p "$W"
cd "$W" || exit 1

# kinds <kinds>: those that there are tools for.
kinds() {
    local kind
    for kind in "$@"; do
        case $kind in exfat*) exfat_tools || continue ;; esac
        echo "$kind"
    done
}
exfat_tools || echo "skipped exFAT"

# format <kind> <image>: a new disk. The last three are small enough to get full.
format() {
    local size how
    case $1 in
        fat12) size=2 how="-F 12 -s 1" ;;
        fat12-large) size=15 how="-F 12 -s 8" ;;
        fat16) size=9 how="-F 16 -s 1" ;;
        fat16-large) size=300 how="-F 16 -s 64" ;;
        fat32) size=40 how="-F 32 -s 1" ;;
        fat32-large) size=600 how="-F 32 -s 16 -a" ;;
        fat12-4k) size=9 how="-F 12 -s 1 -S 4096" ;;
        fat16-4k) size=40 how="-F 16 -s 1 -S 4096" ;;
        fat32-4k) size=300 how="-F 32 -s 1 -S 4096" ;;
        fat12-full) size=1 how="-F 12 -s 8" ;;
        fat16-full) size=3 how="-F 16 -s 1" ;;
        fat32-full) size=2 how="-F 32 -s 1" ;;
        exfat) size=40 how="-c 4K" ;;
        exfat-small) size=3 how="-c 512 -b 4K" ;;
        exfat-large) size=600 how="-c 128K" ;;
        exfat-full) size=1 how="-c 512 -b 4K" ;;
        exfat-6-gb) size=6000 how="-c 32K" ;;
        exfat-4k) size=40 ;;
    esac
    rm -f "$2"
    # mkfs.exfat only does this for a real disk.
    case $1 in exfat*4k)
        "$OMG_NATIVE" "$HERE/../fixtures/os/exfat-disk.omg" "$2" "$size" 4096
        return ;;
    esac
    truncate -s "${size}M" "$2"
    # shellcheck disable=SC2086
    "mkfs.${1%%[0-9-]*}" $how "$2" >/dev/null 2>&1 || echo "formatting with $how failed"
}

# judge <kind> <image>: what the other side says about it, and fails if it is not
# in order.
judge() { "fsck.${1%%[0-9-]*}" -n "$2" 2>&1; }

# take_out <kind> <image> <directory>: everything that is on it.
take_out() {
    case $1 in
        fat*) mcopy -s -n -i "$2" '::*' "$3/" 2>&1 | head -n 3 ;;
        *) exfat_take_out "$2" "$3" ;;
    esac
}

# Random changes, and the disk is as it should be afterwards.
random() {
    local img="random-$1-$2.img" out
    format "$1" "$img"
    out=$("$FAT" random "$img" "$2" 2500 2>&1 | head -n 8) || true
    case "$out" in changes:*) ;; *) echo "WRONG $1, seed $2: $out" ;; esac
    out=$(judge "$1" "$img") || echo "WRONG $1, seed $2: $out"
    # Everything that is on it, by our code and by another. mtools has no emoji.
    mkdir -p "$img.ours" "$img.theirs"
    "$FAT" export "$img" "$img.ours" || echo "WRONG $1, seed $2: export"
    case $1 in fat*) find "$img.ours" -depth -name '*😀*' ;; esac | while IFS= read -r out; do
        mv "$out" "${out%/*}/$(printf '%s' "${out##*/}" | sed 's/😀/__/g')"
    done
    take_out "$1" "$img" "$img.theirs"
    diff -r "$img.ours" "$img.theirs" | head -n 5
    case $1 in exfat*) exfat_look_at_map "$img" | sed "s/^/WRONG $1, seed $2: /" ;; esac
    [ -n "$(ls "$img.theirs")" ] || echo "WRONG $1, seed $2: nothing on it"
    rm -rf "$img" "$img.ours" "$img.theirs"
}

# What fsck.fat may find when the power went in the middle of something: clusters
# that nothing uses, a mark that says so, the second FAT not yet like the first,
# a file with more clusters than it needs, and long names without the short one.
cat > allowed <<'EOS'
^fsck\.fat 4
^ *$
^/
 files, .* clusters$
^Dirty bit is set
^ Automatically removing dirty bit
^Reclaimed .* unused cluster
^Leaving filesystem unchanged
^Free cluster summary
^  Auto-correcting
^There are differences between boot sector and its backup
^This is mostly harmless
^  65:01/00$
^  Not automatically fixing this
^FATs differ but appear to be intact
^  Using first FAT
^  File size is .* bytes, cluster chain length is > 
^  Truncating file to [1-9]
^Orphaned long file name part
^  Auto-deleting
^Long filename fragment
^  (Maybe the start bit
^  Not auto-correcting this
EOS
# And while something gets another name, it may have both.
{
    cat allowed
    cat <<'EOS'
^  share clusters
^  Truncating second to
^  File size is .* bytes, cluster chain length is 0 bytes
^  Truncating file to 0 bytes
^  Invalid '\.\.' entry in the second slot
^  Expected a valid '\..*' entry in the .* slot, found free entry
^  Creating
^  Duplicate directory entry
^  First  
^  Second  
^  Auto-renaming second
^  Renamed to
EOS
} > allowed-rename
# The same for fsck.exfat, which says less about it.
cat > allowed-exfat <<'EOS'
^exfatprogs version
^$
: clean\. directories
: corrupted\. directories
: files corrupted [0-9]*, files fixed 0$
: more clusters are allocated\. truncate to
EOS
{
    cat allowed-exfat
    echo ': cluster is already allocated for the other file\. truncated to'
} > allowed-exfat-rename

# The power goes at each of the writes of a few changes.
cut() {
    local img="cut-$1-$2.img" at out list
    format "$1" "$img"
    for at in $(seq 0 60); do
        cp --sparse=always "$img" "$img.now"
        out=$("$FAT" cut "$img.now" "$2" 12 "$at" 2>&1)
        list=allowed
        case $1 in exfat*) list=allowed-exfat ;; esac
        case "$out" in *"got another name"*) list=$list-rename ;; esac
        case "$out" in
            *WRONG* | *left:*) echo "WRONG $1, seed $2, cut at $at: $out" | head -n 5 ;;
            *changes:*) ;;
            *) echo "WRONG $1, seed $2, cut at $at: it does not work: $out" | head -n 5 ;;
        esac
        judge "$1" "$img.now" | grep -v -f "$list" | sed "s/^/WRONG $1, seed $2, cut at $at: /" | head -n 5
        case $1 in exfat*) exfat_look_at_map "$img.now" lost | sed "s/^/WRONG $1, seed $2, cut at $at: /" ;; esac
    done
    rm -f "$img" "$img.now"
}

# Disks with mistakes: nothing may crash or hang.
damaged() {
    local seed out
    for seed in $(seq "$2" "$3"); do
        out=$(timeout 60 "$FAT" damaged "full-$1.img" "$seed" 200 2>&1)
        case "$out" in
            *survived* | *"there is no FAT volume" | *"the volume cannot be mounted") ;;
            *) echo "WRONG $1, seed $seed: $out" | tail -n 3 ;;
        esac
    done
}

# Disks from strangers, mounted as the desktop does it: tests/os/hostile.omg.
hostile() {
    local seed out
    for seed in $(seq "$2" "$3"); do
        out=$(timeout 60 "$FAT" hostile "$1.img" "$seed" 150 2>&1 | tr -d '\0')
        case "$out" in
            *survived*) ;;
            *) echo "WRONG $1, seed $seed: $(printf '%s\n' "$out" | tail -n 3)" ;;
        esac
    done
}

# With no more room for the stack than the kernel has.
worst() {
    local out
    out=$(env -i "$(command -v timeout)" 120 "$(command -v prlimit)" --stack=16384 "$FAT" worst "$1.img" 2>&1)
    case "$out" in
        *WRONG* ) printf '%s\n' "$out" | grep WRONG ;;
        *survived*) ;;
        *) echo "WRONG $1: $(printf '%s\n' "$out" | tail -n 3)" ;;
    esac
}

# What has to be tried on purpose.
special() {
    local img="special-$1.img" out
    format "$1" "$img"
    out=$("$FAT" special "$img" 2>&1 | grep -v 'something in a directory is damaged and not shown')
    [ "$out" = "all right" ] || echo "WRONG $1: $out" | head -n 8
    out=$(judge "$1" "$img") || echo "WRONG $1: $out"
    case $1 in exfat*) exfat_look_at_map "$img" | sed "s/^/WRONG $1: /" ;; esac
    rm -f "$img"
}

# jobs_of <name> <command lines...>: side by side, and one line if all is well.
jobs_of() {
    local name="$1" out
    shift
    out=$(printf '%s\n' "$@" | xargs -P "$(nproc)" -d '\n' -n 1 bash -c 2>&1)
    if [ -z "$out" ]; then echo "ok $name"; else printf '%s: %s\n' "$name" "$out"; fi
}
export -f format judge exfat_listed exfat_take_out exfat_look_at_map take_out random cut damaged hostile worst special

lines=()
for kind in $(kinds fat12 fat12-large fat16 fat16-large fat32 fat32-large exfat exfat-small exfat-large \
    fat12-4k fat16-4k fat32-4k exfat-4k); do
    for seed in 1 2; do lines+=("random $kind $seed"); done
done
jobs_of "random changes" "${lines[@]}"

lines=()
for kind in $(kinds fat12-full fat16-full fat32-full exfat-full); do
    for seed in 3 4 5; do lines+=("random $kind $seed"); done
done
jobs_of "until it is full" "${lines[@]}"

lines=()
for kind in $(kinds fat12 fat16 fat32 fat32-large exfat exfat-small fat12-4k fat32-4k exfat-4k); do
    for seed in 4 5 8; do lines+=("cut $kind $seed"); done
done
jobs_of "power cuts" "${lines[@]}"

lines=()
for kind in $(kinds fat12 fat16 fat32 exfat-small exfat-4k); do
    format $kind full-$kind.img
    "$FAT" random full-$kind.img 5 400 >/dev/null
    for seed in 1 41 81 121; do lines+=("damaged $kind $seed $((seed + 39))"); done
done
jobs_of "damaged disks" "${lines[@]}"

# The last two of these disks have three partitions, and in one of them is a volume of
# OMGFS that tests/os.sh has made.
lines=()
disks=()
for kind in $(kinds fat12 fat16 fat32 exfat exfat-small fat16-4k exfat-4k); do
    format $kind stranger-$kind.img
    "$FAT" random stranger-$kind.img 5 400 >/dev/null
    disks+=("stranger-$kind")
done
for table in dos gpt; do
    truncate -s 30M stranger-$table.img
    printf 'label: %s\nstart=2048,size=6144\nstart=12288,size=4096\nstart=20480,size=8192\n' $table | sfdisk -q stranger-$table.img
    dd if=stranger-fat12.img of=stranger-$table.img bs=512 seek=12288 conv=notrunc status=none
    dd if=omgfs.img of=stranger-$table.img bs=512 seek=20480 conv=notrunc status=none
    [ ! -e stranger-exfat-small.img ] || dd if=stranger-exfat-small.img of=stranger-$table.img bs=512 seek=2048 conv=notrunc status=none
    disks+=("stranger-$table")
done
# The same for a disk with large sectors, which is only a GPT with one volume.
disks+=(stranger-gpt-4k)
truncate -s 45M stranger-gpt-4k.img
printf 'g\nn\n1\n256\n+10239\nw\n' | fdisk -b 4096 stranger-gpt-4k.img >/dev/null
dd if=stranger-fat16-4k.img of=stranger-gpt-4k.img bs=1M seek=1 conv=notrunc status=none
for disk in "${disks[@]}"; do
    for seed in 1 31 61; do lines+=("hostile $disk $seed $((seed + 29))"); done
    case $disk in *fat12 | *exfat-small | *dos | *gpt | *4k) ;; *) lines+=("worst $disk") ;; esac
done
jobs_of "disks from strangers" "${lines[@]}"

lines=()
for kind in $(kinds fat12 fat16 fat16-large fat32 fat32-large exfat exfat-small exfat-6-gb \
    fat16-4k fat32-4k exfat-4k); do lines+=("special $kind"); done
jobs_of "special cases" "${lines[@]}"

# Tables of partitions as sfdisk writes them. It is asked where they start.
if ! command -v sfdisk >/dev/null; then
    echo "skipped partitions"
    exit 0
fi
table() {
    truncate -s 60M "$1"
    printf '%s\n' "$2" | sfdisk -q "$1" || echo "sfdisk failed"
}
starts() {
    sfdisk -d "$1" | grep 'start=' | grep -v 'type=[5f],\|type=[5f]$' | sed 's/.*start= *\([0-9]*\).*/\1/'
}
ours() {
    "$FAT" list "$1" | sed -n 's/.*, from //p'
}
table mbr.img 'label: dos
size=20480,type=c
size=8192,type=7
type=5
size=16384,type=b
size=10000,type=83
size=9000,type=e'
table gpt.img 'label: gpt
size=20480,type=U
size=8192,name="two words"
size=16384'
cp gpt.img gpt-first.img        # without the first table
dd if=/dev/zero of=gpt-first.img bs=512 seek=1 count=3 conv=notrunc 2>/dev/null
cp gpt.img gpt-entry.img        # only its checksum is wrong
printf 'X' | dd of=gpt-entry.img bs=1 seek=1060 conv=notrunc 2>/dev/null
# A disk without partitions gets some, and its first sector still looks like FAT.
truncate -s 60M was-fat.img
mkfs.fat -F 32 was-fat.img >/dev/null
printf 'label: dos\nstart=2048,size=16384,type=e\nstart=20480,size=16384,type=e\n' | sfdisk -q --wipe never was-fat.img
[ "$(dd if=was-fat.img bs=1 skip=82 count=5 status=none)" = FAT32 ] || echo "sfdisk took the old FAT away"
# Disks with sectors of 4096 bytes, which only fdisk makes in a file. Ours are in 512.
truncate -s 60M gpt-4k.img
cp gpt-4k.img mbr-4k.img
printf 'g\nn\n1\n256\n+2559\nn\n2\n\n+1023\nn\n3\n\n\nw\n' | fdisk -b 4096 gpt-4k.img >/dev/null
printf 'o\nn\np\n1\n256\n+2559\nn\ne\n2\n\n\nn\n\n+1023\nn\n\n+511\nw\n' | fdisk -b 4096 mbr-4k.img >/dev/null
cp gpt-4k.img gpt-first-4k.img
dd if=/dev/zero of=gpt-first-4k.img bs=4096 seek=1 count=3 conv=notrunc 2>/dev/null
starts_4k() {
    fdisk -b 4096 -l -o Start,Type "$1" | sed '1,/^ *Start/d' | grep -v Extended | awk '{ print $1 * 8 }'
}
want=$(starts gpt.img)
out=""
[ "$(ours mbr.img)" = "$(starts mbr.img)" ] || out="$out mbr"
for img in gpt gpt-first gpt-entry; do
    [ "$(ours $img.img)" = "$want" ] || out="$out $img"
done
for img in gpt-4k mbr-4k; do
    [ "$(ours $img.img)" = "$(starts_4k $img.img)" ] || out="$out $img"
    [ "$(ours $img.img | wc -l)" = 3 ] || out="$out fdisk"
done
[ "$(ours gpt-first-4k.img)" = "$(starts_4k gpt-4k.img)" ] || out="$out gpt-first-4k"
[ "$(ours was-fat.img)" = "2048
20480" ] || out="$out was-fat"
[ "$(echo "$want" | wc -l)" = 3 ] || out="$out sfdisk"
if [ -z "$out" ]; then echo "ok partitions"; else echo "partitions: WRONG$out"; fi

# What Windows has encrypted for sticks begins like FAT32. Writing to it would damage it.
encrypted() {
    mkfs.fat -F 32 -s 1 to-go.img >/dev/null
    { printf 'MSWIN4.1' | dd of=to-go.img bs=1 seek=3 conv=notrunc
      # shellcheck disable=SC2059
      printf "$1"'\0\0\x10\0\0\0\0\0\0\0\x20\0\0\0\0\0\0\0\x30' | dd of=to-go.img bs=1 seek=424 conv=notrunc; } 2>/dev/null
    dd if=to-go.img of=to-go-in.img bs=512 seek=2048 conv=notrunc 2>/dev/null
    echo "$("$FAT" list to-go.img | grep -c FAT) $("$FAT" list to-go-in.img | grep -c FAT)"
}
truncate -s 40M to-go.img
table to-go-in.img 'label: dos
start=2048,size=100000,type=c'
out="$(encrypted '\x3b\xd6\x67\x49\x29\x2e\xd8\x4a\x83\x99\xf6\xa3\x39\xe3\xd0\x01'), $(
    encrypted '\x3b\x4d\xa8\x92\x80\xdd\x0e\x4d\x9e\x4e\xb1\xe3\x28\x4e\xae\xd8'), $(
    encrypted '\x3b\x4d\xa8\x92\x80\xdd\x0e\x4d\x9e\x4e\xb1\xe3\x28\x4e\xae\xd9')"
if [ "$out" = "0 0, 0 0, 1 1" ]; then echo "ok sticks that Windows has encrypted"; else echo "sticks that Windows has encrypted: $out"; fi

# One of these is mounted in a directory of the other.
for at in 2048 20480; do mkfs.fat -F 16 -s 1 --offset $at was-fat.img 8192 >/dev/null 2>&1; done
out=$("$FAT" two was-fat.img 2>&1)
if [ "$out" = "all right" ]; then echo "ok two volumes"; else echo "two volumes: $out"; fi
