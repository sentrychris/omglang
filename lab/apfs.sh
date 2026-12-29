# apfs.sh WORK OUT
W=$1 OUT=$2 here=$(cd "$(dirname "$0")" && pwd)
set -x
attach() { hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$1" | head -1 | awk '{print $1}'; }
drop() { hdiutil detach "$1" || { sleep 2; hdiutil detach -force "$1"; }; }
list() { sudo "$W/ft" tree "$1" > "$OUT/$2.txt" 2> "$OUT/$2.err"; wc -l "$OUT/$2.txt"; }
save() { gzip -9 -n < "$W/$1.img" > "$OUT/$1.img.gz"; }
quiet() { sudo mkdir -p .fseventsd; sudo touch .fseventsd/no_log; }
# small enough for the repository
fill() {
    mkdir -p a/b/c "with space" many packed
    echo hello > a/hello.txt; seq 6000 > a/numbers; ln a/numbers a/b/linked; : > a/empty
    echo x > "größe.txt"; echo y > "漢字"; echo z > "😀 smile"; echo q > "with space/a file"; echo c > "a:colon"
    echo long > "$(printf 'n%.0s' $(seq 255))"
    echo longer > "$(printf '漢%.0s' $(seq 200))"
    for i in $(seq 150); do echo "$i" > "many/file $i"; done
    ln -s a/hello.txt link; ln -s "$(printf 'far/%.0s' $(seq 250))" far
    mkfile -n 3m a/hole; echo middle | dd of=a/hole bs=1 seek=2000000 conv=notrunc
    cp -c a/numbers a/clone || cp a/numbers a/clone; echo changed | dd of=a/clone bs=1 seek=9000 conv=notrunc
    xattr -w test value a/hello.txt; xattr -w large "$(seq 3000)" a/hello.txt
    chmod 640 a/hello.txt; chmod 4755 a/numbers; chflags hidden a/empty
    mkfifo pipe; sudo mknod device b 1 3; sudo chown 501:12 a/empty
    seq 40000 > packed/big; seq 300 > packed/small; { head -c 5000 /dev/urandom; } > packed/noise
    for i in big small noise; do ditto --hfsCompression packed/$i packed/zlib-$i; done
    for k in 3 7 9 11; do cp packed/small packed/$k-small; "$W/pack" $k packed/$k-small; done
    for k in 8 10 12; do for i in big small noise; do cp packed/$i packed/$k-$i; "$W/pack" $k packed/$k-$i; done; done
    for i in packed/*; do cmp "$i" packed/$(echo "$i" | sed 's/.*-//; s/.*\///'); done
    ls -lO packed
    python3 - <<'END'
import os
# files in many pieces: each grows a little in turn, and what is between them goes
f=[open("pieces%d"%i,"wb") for i in range(3)]
for k in range(40):
    for i in range(3): f[i].write(b"%d %d\n"%(i,k)*700); f[i].flush(); os.fsync(f[i].fileno())
    with open("between%d"%k,"wb") as b: b.write(b"b"*5000); b.flush(); os.fsync(b.fileno())
for k in range(0,40,2): os.unlink("between%d"%k)
END
    touch -t 196901020304.05 a/b/c; touch -t 203901020304.05 a/hello.txt; touch -t 210001020304.05 a/b/linked
}
part() { diskutil apfs list | grep -o "disk[0-9]*s1" | tail -1; }
# one NAME SIZE newfs options: a container that is all of the disk
one() {
    local name=$1 size=$2 dev vol i; shift 2
    mkfile -n "$size" "$W/$name.img"; dev=$(attach "$W/$name.img")
    newfs_apfs "$@" "$dev" || return 1
    sleep 2; vol=$(part); mkdir -p "$W/m"; sudo mount_apfs "/dev/$vol" "$W/m"; mount | tail -1; sudo chown "$(id -u)" "$W/m"
    (cd "$W/m" && quiet)
    if [ -n "$crash" ]; then
        (cd "$W/m" && eval "$work") & for i in 1 2 3; do sleep 2; cp -c "$W/$name.img" "$W/$name-crash$i.img"; done; wait $!
    else (cd "$W/m" && eval "$work"); fi
    sync; list "$W/m" "$name"; sudo umount "$W/m" || diskutil unmount force "$W/m"; drop "$dev"; save "$name"
    [ -n "$crash" ] || return 0
    for i in 1 2 3; do
        save "$name-crash$i"; dev=$(attach "$W/$name-crash$i.img"); sleep 1; vol=$(part)
        sudo mount_apfs -o rdonly "/dev/$vol" "$W/m" && { list "$W/m" "$name-crash$i"; sudo umount "$W/m"; }; drop "$dev"
    done
}
# old NAME SIZE newfs_hfs options: the same with HFS+
old() {
    local name=$1 size=$2 dev i; shift 2
    mkfile -n "$size" "$W/$name.img"; dev=$(attach "$W/$name.img"); newfs_hfs "$@" "$dev" || return 1
    mkdir -p "$W/m"; sudo mount_hfs "$dev" "$W/m"; mount | tail -1; sudo chown "$(id -u)" "$W/m"; (cd "$W/m" && quiet)
    if [ -n "$crash" ]; then
        (cd "$W/m" && eval "$work") & for i in 1 2 3 4 5 6; do sleep 1.3; cp -c "$W/$name.img" "$W/$name-crash$i.img"; done; wait $!
    else (cd "$W/m" && eval "$work"); fi
    sync; list "$W/m" "$name"; sudo umount "$W/m" || diskutil unmount force "$W/m"; drop "$dev"; save "$name"
    [ -n "$crash" ] || return 0
    for i in 1 2 3 4 5 6; do
        save "$name-crash$i"; dev=$(attach "$W/$name-crash$i.img")
        sudo mount_hfs "$dev" "$W/m" && { list "$W/m" "$name-crash$i"; sudo umount "$W/m"; }; drop "$dev"
    done
}
links() {
    fill; mkdir -p backup/first/files/deep backup/second; echo one > backup/first/files/one; echo two > backup/first/files/deep/two
    sudo "$W/hln" backup/first/files backup/second/files; "$W/hln" backup/first/files backup/second/files; ls -laiR backup
}
# states of earlier times
kept() {
    local dev vol s names
    mkfile -n 40m "$W/kept.img"; dev=$(attach "$W/kept.img"); newfs_apfs -v "Kept files" "$dev"; sleep 2; vol=$(part)
    mkdir -p "$W/m" "$W/s"; sudo mount_apfs "/dev/$vol" "$W/m"; sudo chown "$(id -u)" "$W/m"; (cd "$W/m" && quiet; mkdir -p a/b; seq 3000 > a/numbers; echo one > one; echo x > a/b/x; ln one two); sync
    sudo "$W/snap" "$W/m" first || sudo tmutil localsnapshot "$W/m"
    (cd "$W/m"; rm one a/b/x; seq 5000 > a/numbers; echo new > new; mkdir c); sync; sleep 1
    sudo "$W/snap" "$W/m" com.apple.TimeMachine.2026-12-24-101500.local || sudo tmutil localsnapshot "$W/m"
    (cd "$W/m"; rm -r a; echo last > two; seq 700 > c/more); sync
    names=$(diskutil apfs listSnapshots "$vol" | sed -n 's/.*Name: *//p'); echo "$names"; diskutil apfs listSnapshots "$vol"
    list "$W/m" kept
    for s in $names; do sudo mount_apfs -o rdonly -s "$s" "/dev/$vol" "$W/s" || sudo mount_apfs -o rdonly -s "$s" "$W/m" "$W/s"; list "$W/s" "kept-$s"; sudo umount "$W/s"; done
    sudo umount "$W/m"; drop "$dev"; save kept
}
kept
crash= work=fill
one mac 40m -v "Mac files"
one mac-exact 60m -e -b 16384 -v "Exact files"
work=links; old hfs 40m -J 512k -v "Old Mac"
work=links; old hfsx 40m -s -b 512 -v "Old exact"
crash=1
for s in 1 2 3 4; do work="python3 $here/play.py $s 900 ."; one "random$s" 90m -v "Random $s"; done
n=0; for o in "-J 512k" "-J 1m -s" "-J 8m -b 1024" "-J 512k -b 8192"; do n=$((n+1)); work="python3 $here/play.py $n 900 ."; old "oldrandom$n" 90m $o -v "Old $n"; done
crash=
# several volumes, one of them encrypted, as Disk Utility makes them
mkfile -n 1600m "$W/several.img"; dev=$(attach "$W/several.img"); diskutil partitionDisk "$dev" GPT APFS One 100%
sleep 2; c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}'); diskutil apfs list
diskutil apfs addVolume "$c" APFS Two; diskutil apfs addVolume "$c" APFSX Secret -passphrase "größe 1" -passphraseHint "how large"; diskutil apfs list
for v in One Two Secret; do sudo diskutil enableOwnership "/Volumes/$v"; (cd "/Volumes/$v" && quiet; if [ $v = Two ]; then python3 "$here/play.py" 9 120 .; else fill; fi); sync; list "/Volumes/$v" "several-$v"; done > "$OUT/several.log" 2>&1
diskutil apfs listCryptoUsers "$c"; diskutil unmountDisk "$dev"; diskutil unmountDisk force "$c"; drop "$dev"; save several

# Core Storage, as Macs had it from 2011 to 2017
diskutil cs
group() { diskutil cs list | grep "Logical Volume Group" | tail -1 | grep -o "[-0-9A-F]*$"; }
volume() { diskutil cs list | grep "Logical Volume [-0-9A-F]*$" | tail -1 | grep -o "[-0-9A-F]*$"; }
core() {
    local how=$1 dev i; mkfile -n 300m "$W/core-$how.img"; dev=$(attach "$W/core-$how.img"); diskutil partitionDisk "$dev" GPT JHFS+ "Core $how" 100%; sleep 1
    case $how in
        new) diskutil unmountDisk "$dev"; diskutil cs create "Group" "${dev}s1"; printf 'größe 1' | diskutil cs createVolume "$(group)" jhfs+ "Core $how" 100% -stdinpassphrase ;;
        plain) diskutil unmountDisk "$dev"; diskutil cs create "Group" "${dev}s1"; diskutil cs createVolume "$(group)" jhfs+ "Core $how" 100% ;;
        changed) (cd "/Volumes/Core $how" && quiet; fill); printf 'größe 1' | diskutil cs convert "/Volumes/Core $how" -stdinpassphrase ;;
        back) (cd "/Volumes/Core $how" && quiet; fill); diskutil cs convert "/Volumes/Core $how" ;;
    esac
    sleep 3; sudo diskutil enableOwnership "/Volumes/Core $how"
    case $how in new|plain) (cd "/Volumes/Core $how" && quiet; fill) ;; esac
    for i in $(seq 40); do diskutil cs list | grep -q "Conversion Progress: *[0-9]" || break; sleep 3; done
    sync; diskutil cs list; list "/Volumes/Core $how" "core-$how"; diskutil unmountDisk "$dev"; diskutil unmount "/Volumes/Core $how"; diskutil cs list | head -5; drop "$dev"; save "core-$how"
}
for h in new plain changed back; do core $h; done > "$OUT/core.log" 2>&1

# the disk of this Mac itself, read by us beside what it says: only counts and names are kept
csrutil status; diskutil apfs list
store=$(diskutil info -plist / | plutil -extract APFSPhysicalStores.0.APFSPhysicalStore raw -)
size=$(diskutil info -plist "$store" | plutil -extract Size raw -)
data=$(diskutil info -plist /System/Volumes/Data | plutil -extract VolumeName raw -)
name=$(diskutil info -plist / | plutil -extract VolumeName raw -)
sudo "$W/system" volumes "/dev/$store" "$size"
sudo "$W/system" probe "/dev/$store" "$size" "$name"
for what in /bin /usr/bin /usr/lib /sbin /System/Library/Fonts /System/Library/CoreServices /usr/share; do sudo "$W/system" compare "/dev/$store" "$size" "$name" "$what" "" ; done
for what in /usr/local /Applications /Library /Users; do sudo "$W/system" compare "/dev/$store" "$size" "$data" "$what" /System/Volumes/Data; done

# an older state of the disk of this Mac
sudo mkdir -p /usr/local/states/deep; seq 100000 | sudo tee /usr/local/states/numbers > /dev/null; echo one | sudo tee /usr/local/states/deep/one; sync
sudo tmutil localsnapshot; sudo rm /usr/local/states/deep/one; seq 300 | sudo tee /usr/local/states/numbers > /dev/null; echo two | sudo tee /usr/local/states/two; sync; sleep 3
tmutil listlocalsnapshots /System/Volumes/Data; diskutil apfs listSnapshots /System/Volumes/Data
sudo "$W/system" states "/dev/$store" "$size" "$data"
s=$(tmutil listlocalsnapshots /System/Volumes/Data | grep com.apple.TimeMachine | tail -1); mkdir -p "$W/s"
sudo mount_apfs -o rdonly -s "$s" /System/Volumes/Data "$W/s"; ls -R "$W/s/usr/local/states"
sudo "$W/system" compare "/dev/$store" "$size" "$data" /usr/local "$W/s" "$s"
sudo "$W/system" compare "/dev/$store" "$size" "$data" /usr/local /System/Volumes/Data
sudo umount "$W/s"

# Time Machine itself, with next to nothing to back up
mkfile -n 6g "$W/time.img"; dev=$(attach "$W/time.img"); diskutil partitionDisk "$dev" GPT APFS Backups 100%; sleep 2
mkdir -p ~/Documents/letters; echo one > ~/Documents/letters/one; seq 2000 > ~/Documents/letters/numbers
for p in /Applications /Library /opt /private /usr /cores /Users/Shared $(ls -d ~/* ~/.[a-z]* | grep -v Documents); do sudo tmutil addexclusion -p "$p"; done
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
sudo tmutil setdestination /Volumes/Backups; tmutil destinationinfo
limit 400 sudo tmutil startbackup --block; rm ~/Documents/letters/one; seq 9 > ~/Documents/letters/numbers; sleep 61
limit 300 sudo tmutil startbackup --block; sudo tmutil status; sudo tmutil listbackups
c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}'); diskutil apfs list "$c"; diskutil apfs listSnapshots "${c}s1"; ls -la /Volumes/Backups /Volumes/.timemachine/*/*
sudo diskutil unmountDisk force "$c"; drop "$dev"; save time; ls -la "$OUT/time.img.gz"
start=$(fdisk "$W/time.img" | head -3; gpt -r show "$W/time.img" | sort -n -k2 | tail -3); echo "$start"
[ "$(stat -f %z "$OUT/time.img.gz")" -lt 150000000 ] || rm "$OUT/time.img.gz"
