# apfs.sh WORK OUT
W=$1 OUT=$2 here=$(cd "$(dirname "$0")" && pwd)
set -x
attach() { hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$1" | head -1 | awk '{print $1}'; }
fill() {
    mkdir -p a/b/c "with space" many
    echo hello > a/hello.txt
    seq 6000 > a/numbers
    ln a/numbers a/b/linked
    : > a/empty
    echo x > "größe.txt"; echo y > "漢字"; echo z > "😀 smile"; echo q > "with space/a file"
    echo long > "$(printf 'n%.0s' $(seq 255))"
    for i in $(seq 400); do echo "$i" > "many/file $i"; done
    ln -s a/hello.txt link
    ln -s "$(printf 'far/%.0s' $(seq 250))" far
    mkfile -n 9m a/hole; echo middle | dd of=a/hole bs=1 seek=5000000 conv=notrunc
    cp -c a/numbers a/clone; echo changed | dd of=a/clone bs=1 seek=9000 conv=notrunc
    xattr -w test value a/hello.txt
    chmod 640 a/hello.txt; chmod 4755 a/numbers; chflags hidden a/empty
    mkfifo pipe; sudo mknod device b 7 9; sudo chown 501:12 a/empty
    mkdir packed; seq 40000 > packed/big; seq 300 > packed/small; head -c 200000 /dev/urandom > packed/noise
    for i in big small noise; do ditto --hfsCompression packed/$i packed/zlib-$i; done
    for k in 3 7 9 11; do cp packed/small packed/$k-small; "$W/pack" $k packed/$k-small; done
    for k in 8 10 12; do for i in big small noise; do cp packed/$i packed/$k-$i; "$W/pack" $k packed/$k-$i; done; done
    for i in packed/*; do cmp "$i" packed/$(echo "$i" | sed 's/.*-//; s/.*\///'); done
    ls -lO packed; xattr -l packed/* | cut -c1-120 | head -60
    touch -t 196901020304.05 a/b/c; touch -t 210001020304.05 a/b/linked
}
list() { "$W/ft" tree "$1" > "$OUT/$2.txt" 2> "$OUT/$2.err"; wc -l "$OUT/$2.txt"; }
save() { gzip -9 < "$W/$1.img" > "$OUT/$1.img.gz"; }
# one NAME SIZE newfs options: a container that is all of the disk
one() {
    local name=$1 size=$2 dev vol; shift 2
    mkfile -n "$size" "$W/$name.img"; dev=$(attach "$W/$name.img")
    newfs_apfs "$@" "$dev" || return 1
    sleep 2; diskutil list
    vol=$(diskutil apfs list | grep -o "disk[0-9]*s1" | tail -1)
    mkdir -p "$W/m"; sudo mount_apfs "/dev/$vol" "$W/m" || diskutil mount -mountPoint "$W/m" "$vol"
    mount | tail -2; sudo chown "$(id -u)" "$W/m"
    (cd "$W/m" && eval "$work"); [ -n "$crash" ] && sleep $((RANDOM % 4)) || sync
    [ -z "$crash" ] || { cp "$W/$name.img" "$W/$name-crash.img"; }
    list "$W/m" "$name"; sudo umount "$W/m" || diskutil unmount force "$W/m"; hdiutil detach "$dev" || hdiutil detach -force "$dev"
    save "$name"
    [ -n "$crash" ] || return 0
    # What a Mac makes of the copy that was taken while it was in use
    save "$name-crash"; dev=$(attach "$W/$name-crash.img"); sleep 2; vol=$(diskutil apfs list | grep -o "disk[0-9]*s1" | tail -1)
    sudo mount_apfs -o rdonly "/dev/$vol" "$W/m"; list "$W/m" "$name-crash"; sudo umount "$W/m"; hdiutil detach "$dev" || hdiutil detach -force "$dev"
}
crash= work=fill
one plain 60m -v "Mac files"
one sensitive 60m -e -v Sensitive
one large-blocks 100m -b 16384 -v Large
crash=1
for s in 1 2 3 4 5 6; do work="python3 $here/play.py $s 600 ."; one "random$s" 80m -v "Random $s"; done
crash=
# several volumes, one of them encrypted, as Disk Utility makes them
mkfile -n 200m "$W/several.img"; dev=$(attach "$W/several.img"); diskutil partitionDisk "$dev" GPT APFS One 100%
sleep 2; c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}'); diskutil apfs list
diskutil apfs addVolume "$c" APFS Two; diskutil apfs addVolume "$c" APFSX Secret -passphrase "größe 1"; diskutil apfs list
for v in One Two Secret; do (cd "/Volumes/$v" && if [ $v = Two ]; then python3 "$here/play.py" 9 200 .; else fill; fi); sync; list "/Volumes/$v" "several-$v"; done
diskutil apfs listCryptoUsers "$c"; diskutil apfs listUsers "$c"; hdiutil detach "$dev" || hdiutil detach -force "$dev"; save several
# HFS+
mkfile -n 60m "$W/hfs.img"; dev=$(attach "$W/hfs.img"); newfs_hfs -J 1m -v "Old Mac" "$dev"; mkdir -p "$W/m"; sudo mount_hfs "$dev" "$W/m"; sudo chown "$(id -u)" "$W/m"
(cd "$W/m" && fill); sync; list "$W/m" hfs; cp "$W/hfs.img" "$W/hfs-open.img"; sudo umount "$W/m"; hdiutil detach "$dev"; save hfs; save hfs-open
# what the system itself has: only to compare, not to keep
work='mkdir s; for f in /usr/bin/perl /usr/share/dict/words /bin/ls /usr/lib/zsh /System/Library/Fonts/Helvetica.ttc "/System/Library/Fonts/Supplemental/Arial.ttf" /usr/share/man/man1/zshall.1 /usr/bin/log; do ditto "$f" "s/$(basename "$f")"; done; ls -lRO s | head -80'
one system 150m -v System
sudo ls -lO /usr/bin | grep -c compressed; man newfs_apfs | cat | head -80

# the disk of this Mac itself, read by us beside what it says: only counts and names are kept
csrutil status; diskutil apfs list
store=$(diskutil info -plist / | plutil -extract APFSPhysicalStores.0.APFSPhysicalStore raw -)
size=$(diskutil info -plist "$store" | plutil -extract Size raw -)
sudo "$W/system" volumes "/dev/$store" "$size"
for what in "/bin" "/usr/bin" "/usr/lib" "/sbin" "/System/Library/Fonts" "/System/Library/CoreServices"; do sudo "$W/system" compare "/dev/$store" "$size" "$(diskutil info -plist / | plutil -extract VolumeName raw -)" "$what" "" ; done
sudo "$W/system" compare "/dev/$store" "$size" "$(diskutil info -plist /System/Volumes/Data | plutil -extract VolumeName raw -)" "/usr/local" /System/Volumes/Data
sudo "$W/system" compare "/dev/$store" "$size" "$(diskutil info -plist /System/Volumes/Data | plutil -extract VolumeName raw -)" "/Applications" /System/Volumes/Data
