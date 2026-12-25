#!/bin/bash
# Disks of Linux (ext4, ext3, ext2) and Windows (NTFS), which tools/os/foreign reads.
#
# The disks in tests/foreign/disks were made by the real Linux and by ntfs-3g, with
# tests/foreign/make.sh, and the lists beside them are what those say is on them. Where
# there is a root and FUSE, omg-mount shows them as ordinary files to the real Linux as well.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Disks of Linux and Windows (tools/os/foreign)"

FG_W="$TMPDIR_TEST/foreign"
mkdir -p "$FG_W"
FG_DISKS=$PWD/tests/foreign/disks

assert_eq "omg --check finds nothing wrong with them" "" "$("$OMG_NATIVE" --check tools/os/foreign/mount.omg 2>&1)"
for fg_pair in "tests/foreign/foreign_test.omg test" "tools/os/foreign/mount.omg omg-mount"; do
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
        ntfs) echo "an NTFS" ;;
        asleep) echo "an NTFS with clusters of 512 bytes, whose Windows is asleep" ;;
    esac
}
for fg_name in ext4 inline ext2 crash clusters ntfs asleep; do
    gzip -dc "$FG_DISKS/$fg_name.img.gz" > "$FG_W/$fg_name.img"
    "$FG_W/test" list "$FG_W/$fg_name.img" 2>&1 | tr -d '\r' > "$FG_W/$fg_name.got"
    assert_eq "$(fg_what "$fg_name"): every file is the same" "" "$(diff "$FG_DISKS/$fg_name.txt" "$FG_W/$fg_name.got" 2>&1 | head -8)"
done
assert_eq "it says when Windows is only asleep" "1" "$("$FG_W/test" notes "$FG_W/asleep.img" 2>&1 | grep -c '^Windows is only asleep')"
assert_eq "and nothing when all is well" "" "$(for n in ext4 inline ext2 crash clusters ntfs; do "$FG_W/test" notes "$FG_W/$n.img" 2>&1; done)"

assert_eq "what is wrong or strange on an ext2" "short: this is no file
a: this is no file
pipe: this is no file
dev: this is no file" "$("$FG_W/test" linux "$FG_W/ext2.img" "$FG_W/harm.img" 2>&1 | tr -d '\r')"
assert_eq "it says when a part of the journal is wrong" "1" "$("$FG_W/test" journal "$FG_W/clusters.img" 2>&1 | grep -c 'Its latest changes may be missing')"
assert_eq "what is wrong or strange on an NTFS" "notes: 0
Windows is only asleep or was not shut down properly
closed: 0
used again: damaged: file is not the one that was meant
unknown: not supported: a program looks after the contents of this file (0xc0000004)
moved away: not here: only the name of this file is on this disk
in the cloud: not here: only the name of this file is on this disk
here as well: no error
remembered: true" "$("$FG_W/test" windows "$FG_W/ntfs.img" 2>&1 | tr -d '\r' | sed 's/,.*//; s/file [0-9]* is/file is/')"

# --- the command, without mounting anything ---

fg_mount() { "$FG_W/omg-mount" "$@" 2>&1 | tr -d '\r'; }
assert_eq "--look says what it is" '{"kind":"ext4","label":"Linux files"' "$(fg_mount --look "$FG_W/ext4.img" | cut -d, -f1,2)"
assert_eq "--list shows a directory" "             4  tiny" "$(fg_mount --list "$FG_W/ntfs.img" | grep ' tiny$')"
fg_mount --get "$FG_W/ntfs.img" packed/numbers "$FG_W/numbers"
assert_eq "--get copies a compressed file" "$(seq 15000 | cksum)" "$(cksum < "$FG_W/numbers")"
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
{ printf '\353\130\220-FVE-FS-'; head -c 8192 /dev/zero; } > "$FG_W/bitlocker"
assert_eq "BitLocker is called that" "1" "$(fg_mount --look "$FG_W/bitlocker" | grep -c BitLocker)"
head -c 3000000 "$FG_W/ntfs.img" > "$FG_W/cut"
assert_eq "a disk of which the end is missing" "omg-mount: damaged: it is larger than the disk" "$(fg_mount --look "$FG_W/cut")"

# --- damage and nonsense: errors, nothing else, and soon ---

for fg_name in ext4 inline ext2 crash clusters ntfs asleep; do
    "$FG_W/test" change "$FG_W/$fg_name.img" "${OMG_FOREIGN_SEED:-1}" "${OMG_FOREIGN_TIMES:-300}" > "$FG_W/$fg_name.changed" 2>&1 &
done
wait
for fg_name in ext4 inline ext2 crash clusters ntfs asleep; do
    assert_eq "$fg_name: a damaged disk gives only errors" "only errors" "$(tr -d '\r' < "$FG_W/$fg_name.changed")"
done
for fg_name in ext4 ntfs; do
    assert_eq "$fg_name: questions with nonsense in them" "answers and errors" "$("$FG_W/test" ask "$FG_W/$fg_name.img" 1 20000 2>&1 | tr -d '\r')"
done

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

for fg_name in ext4 crash asleep; do
    fg_said=$($fg_root "$FG_W/omg-mount" "$FG_W/$fg_name.img" "$fg_dir" 2>&1)
    assert_eq "$fg_name is mounted" "$([ "$fg_name" = asleep ] && echo "Windows is only asleep" || :)" "${fg_said%%,*}"
    # Links of Windows are where the disk is. The kernel counts the length of a link itself.
    assert_eq "$fg_name: every file is the same through the kernel" "" \
        "$($fg_root "$FG_W/test" tree "$fg_dir" 2>&1 | sed "s| $fg_dir/| /|" | diff "$FG_DISKS/$fg_name.txt" - | head -8)"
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
