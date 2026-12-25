#!/bin/bash
# USB sticks: the program that looks after them (tools/os/sticks), its window
# (tools/apps/sticks), and what the login service says about them.
#
# tests/sticks/sticks_test.omg uses the program on a computer that is only pretended, and
# tests/sticks/window_test.omg the window, without a screen. Then sticks of many sizes are
# made as files, for fsck.fat, fsck.exfat, mtools and cryptsetup. How it is in a whole machine is
# checked in os-sticks.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/os/exfat.sh"
require_native_toolchain

cd "$REPO_ROOT"

SK_W="$TMPDIR_TEST/sticks"
mkdir -p "$SK_W"
PATH="$PATH:/usr/sbin:/sbin"

section "USB sticks (tools/os/sticks, tools/apps/sticks)"

for file in tools/os/sticks/sticks.omg tools/apps/sticks/sticks.omg; do
    assert_eq "omg --check finds nothing wrong with $file" "" "$("$OMG_NATIVE" --check "$file" 2>&1)"
done
for name in sticks_test window_test login_test; do
    if build_for_test "tests/sticks/$name.omg" "$SK_W/$name" > /dev/null 2>&1; then
        pass "$name builds"
    else
        fail "$name builds"
    fi
done

assert_eq "opening, ejecting, erasing, other passwords, and every write that fails" "117/117" "$("$SK_W/sticks_test" 2>&1 | tr -d '\r')"
sk_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$SK_W/window_test" 2>&1 | tr -d '\r')
assert_eq "the window" "PASS" "$(printf '%s\n' "$sk_out" | sed "\$s/^PASS .*/PASS/")"
mkdir "$SK_W/root"
assert_eq "what the login service says about them" "PASS" "$("$SK_W/login_test" "$SK_W/root" 2>&1 | tr -d '\r' | sed "\$s/^PASS .*/PASS/")"

# Only on Linux: the files have holes, or they would be 128 GB.
sk_all=yes
for tool in fsck.fat minfo cryptsetup sfdisk fdisk mkfs.exfat fsck.exfat dump.exfat fls; do
    if command -v "$tool" > /dev/null && [ "$(uname -s)" = Linux ]; then continue; fi
    sk_all=no
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "$tool is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $tool"
    else
        echo "  (skipped: that needs $tool on Linux)"
    fi
done
[ "$sk_all" = yes ] || return 0

"$SK_W/sticks_test" make "$SK_W"
# The partition begins at 1 MiB. Only what is not a hole is copied.
sk_part() { dd if="$SK_W/$1.img" of="$SK_W/$1.part" bs=1M skip=1 count="$2" conv=sparse 2> /dev/null; }
# sk_fat <name> <MiB> <sectors in a cluster> <clusters>
sk_fat() {
    sk_part "$1" 40
    truncate -s "$2M" "$SK_W/$1.part"
    assert_eq "$1.img: fsck.fat finds nothing wrong" "$1.part: 1 files, 1/$4 clusters" "$(cd "$SK_W" && fsck.fat -n "$1.part" 2>&1 | tail -n +2)"
    assert_eq "$1.img: the size of a cluster, and its name" "$3 $(echo "$1" | tr a-z A-Z)" \
        "$(minfo -i "$SK_W/$1.part" :: | sed -n 's/^cluster size: \([0-9]*\) sectors$/\1/p') $(mlabel -s -i "$SK_W/$1.part" :: | sed 's/ *Volume label is \([A-Z]*\).*/\1/')"
    assert_contains "$1.img: sfdisk finds its partition" "W95 FAT32 (LBA)" "$(sfdisk -l "$SK_W/$1.img" 2>&1 | tail -n 1)"
    rm "$SK_W/$1.part" "$SK_W/$1.img"
}
sk_fat small 39 1 78584
sk_fat middle 258 1 520088
sk_fat more 261 8 66681
sk_fat large 8999 16 1150745
sk_fat huge 119999 64 3839030

# sk_exfat <name> <MiB> <bytes in a cluster> <clusters>. The table of capitals has to be
# the one that mkfs.exfat writes: nobody else says when it is another.
truncate -s 64M "$SK_W/theirs"
mkfs.exfat "$SK_W/theirs" > /dev/null 2>&1
sk_capitals() { icat "$1" "$(fls "$1" | sed -n 's/^r.r \([0-9]*\):.\$UPCASE_TABLE.*/\1/p')" > "$SK_W/capitals"; echo "$(wc -c < "$SK_W/capitals") $(sha256sum < "$SK_W/capitals")"; }
sk_theirs=$(sk_capitals "$SK_W/theirs")
assert_contains "mkfs.exfat has a table of capitals" "5836 " "$sk_theirs"
sk_exfat() {
    sk_part "$1" 80
    truncate -s "$2M" "$SK_W/$1.part"
    assert_eq "$1.img: fsck.exfat finds nothing wrong" "$1.part: clean. directories 1, files 0" "$(cd "$SK_W" && fsck.exfat -n "$1.part" 2>&1 | tail -n +2)"
    assert_eq "$1.img: nor is the map of clusters" "" "$(exfat_look_at_map "$SK_W/$1.part")"
    assert_eq "$1.img: its clusters, and its name" "$1 $3 $4 " \
        "$(dump.exfat "$SK_W/$1.part" 2> /dev/null | tr -d '\t' | sed -n 's/^Cluster size://p; s/^Total Clusters://p; s/^Volume label://p' | tr -d ' ' | tr '\n' ' ')"
    assert_eq "$1.img: its capitals" "$sk_theirs" "$(sk_capitals "$SK_W/$1.part")"
    assert_contains "$1.img: sfdisk finds its partition" "HPFS/NTFS/exFAT" "$(sfdisk -l "$SK_W/$1.img" 2>&1 | tail -n 1)"
    rm "$SK_W/$1.part" "$SK_W/$1.img"
}
sk_exfat little 39 4096 9472
sk_exfat quarter 256 4096 65024
sk_exfat above 258 32768 8192
sk_exfat limit 32768 32768 1048416
sk_exfat over 32771 131072 262144
sk_exfat terabyte 1999999 131072 15999488

sk_part locked 100
sk_try() { printf '%s' "$1" | cryptsetup open --test-passphrase --key-file - "$SK_W/locked.part" 2> /dev/null; echo "$?"; }
assert_eq "locked.img: cryptsetup takes its password and no other" "0 2" "$(sk_try "open sesame") $(sk_try "open sesamE")"
"$SK_W/sticks_test" plain "$SK_W/locked.img" "open sesame" "$SK_W/plain"
assert_contains "locked.img: and fsck.fat finds nothing wrong inside" "1 files, 1/" "$(fsck.fat -n "$SK_W/plain" 2>&1)"
"$SK_W/sticks_test" plain "$SK_W/both.img" "open sesame" "$SK_W/plain"
assert_contains "both.img: nor does fsck.exfat" "clean. directories 1, files 0" "$(fsck.exfat -n "$SK_W/plain" 2>&1)"

# With sectors of 4096 bytes. sfdisk cannot be told that an image has those, fdisk can.
sk_table() { fdisk -b 4096 -l -o Start,Sectors,Id "$SK_W/$1.img" 2>&1 | tail -n 1 | tr -s ' '; }
assert_eq "fat-4k.img: fdisk finds its partition" "256 76544 c" "$(sk_table fat-4k | sed 's/^ //')"
sk_part fat-4k 40
truncate -s 299M "$SK_W/fat-4k.part"
assert_eq "fat-4k.img: fsck.fat finds nothing wrong" "fat-4k.part: 1 files, 1/76362 clusters" "$(cd "$SK_W" && fsck.fat -n fat-4k.part 2>&1 | tail -n +2)"
assert_contains "fat-4k.img: with sectors of that size" "4096 bytes per logical sector" "$(fsck.fat -vn "$SK_W/fat-4k.part" 2>&1)"
assert_eq "huge-4k.img: fdisk finds its partition" "256 767999744 7" "$(sk_table huge-4k | sed 's/^ //')"
sk_part huge-4k 200
truncate -s 2999999M "$SK_W/huge-4k.part"
assert_eq "huge-4k.img: fsck.exfat finds nothing wrong" "huge-4k.part: clean. directories 1, files 0" "$(cd "$SK_W" && fsck.exfat -n huge-4k.part 2>&1 | tail -n +2)"
assert_eq "exfat-4k.img: fdisk finds its partition" "256 76544 7" "$(sk_table exfat-4k | sed 's/^ //')"
sk_part exfat-4k 299
assert_eq "exfat-4k.img: fsck.exfat finds nothing wrong" "exfat-4k.part: clean. directories 1, files 0" "$(cd "$SK_W" && fsck.exfat -n exfat-4k.part 2>&1 | tail -n +2)"
assert_eq "exfat-4k.img: nor is the map of clusters" "" "$(exfat_look_at_map "$SK_W/exfat-4k.part")"
assert_eq "exfat-4k.img: its capitals" "$sk_theirs" "$(sk_capitals "$SK_W/exfat-4k.part")"
sk_part locked-4k 299
assert_eq "locked-4k.img: cryptsetup takes its password" "0" "$(printf 'open sesame' | cryptsetup open --test-passphrase --key-file - "$SK_W/locked-4k.part" 2> /dev/null; echo "$?")"
assert_contains "locked-4k.img: and finds units of that size" "sector: 4096 [bytes]" "$(cryptsetup luksDump "$SK_W/locked-4k.part" 2>&1)"
"$SK_W/sticks_test" plain "$SK_W/locked-4k.img" "open sesame" "$SK_W/plain" 4096
assert_contains "locked-4k.img: fsck.fat finds nothing wrong inside" "1 files, 1/" "$(fsck.fat -n "$SK_W/plain" 2>&1)"
rm "$SK_W"/*-4k.*
