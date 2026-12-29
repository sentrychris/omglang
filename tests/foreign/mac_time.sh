#!/bin/bash
# Lets Time Machine make two backups of next to nothing, on a disk in a file. ONLY ON A MAC THAT NOBODY NEEDS,
# such as those of GitHub: it changes what the Mac's own Time Machine does and what it leaves out.
#
#   bin/omg --emit-c tests/foreign/foreign_test.omg foreign_test.c       # where there is an omg
#   bash tests/foreign/mac_time.sh foreign_test.c DIR                    # on the Mac
#   foreign_test needed DIR/time.img tests/foreign/disks/apfs-time.pack  # only what is needed of 6 GB
#
# DIR/apfs-time.txt is what macOS shows, without Spotlight's files: that writes to them where they are, also
# in the backups, until the disk is ejected. Sometimes .com.apple.TimeMachine.IOCheck is still there, 300
# small files with which Time Machine tries a new disk.

set -u
[ "${GITHUB_ACTIONS-}" = true ] || { echo "only for the Macs of GitHub" >&2; exit 1; }
mkdir -p "$2"
out=$(cd "$2" && pwd)
W=$(mktemp -d)
mkdir "$W/state"
cc -O0 -w "$1" -o "$W/foreign_test" -lm

# GitHub has switched it off.
for name in com.apple.backupd com.apple.backupd-helper; do
    sudo launchctl enable "system/$name"
    sudo launchctl bootstrap system "/System/Library/LaunchDaemons/$name.plist"
done
sudo tmutil enable
mkfile -n 6g "$out/disk.img"
dev=$(hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$out/disk.img" | head -1 | awk '{print $1}')
diskutil partitionDisk "$dev" GPT APFS Backups 100%
mkdir -p ~/Documents/letters
echo one > ~/Documents/letters/one
seq 2000 > ~/Documents/letters/numbers
echo three > ~/Documents/größe.txt
ln -s letters/one ~/Documents/link
# Everything but ~/Documents is left out. The same directory can have two paths.
{
    ls -d /System/Volumes/Data/* /System/Volumes/Data/.[a-zA-Z]* | grep -v /Users
    ls -d /usr/local /opt /sw /Applications /Library /private /cores /Users/Shared ~/* ~/.[a-zA-Z]* 2> /dev/null | grep -v Documents
} | while read -r path; do
    sudo tmutil addexclusion -p "$path"
    case $path in /System/* | /Users/*) ;; *) sudo tmutil addexclusion -p "/System/Volumes/Data$path" ;; esac
done
sudo tmutil setdestination /Volumes/Backups
backup() {
    sudo tmutil startbackup
    for _ in $(seq 60); do
        sleep 5
        ! tmutil status | grep -q "Running = 0" || return 0
    done
}
backup
rm ~/Documents/letters/one
seq 9 > ~/Documents/letters/numbers
echo four > ~/Documents/letters/four
backup

# list DIRECTORY PREFIX TAKEN: PREFIX comes in front of each path, and TAKEN goes from there
list() { sudo "$W/foreign_test" tree "$1" | grep -v Spotlight | grep "^$3/" | sed "s|^$3/|$2/|"; }
volume=$(diskutil info -plist /Volumes/Backups | plutil -extract DeviceIdentifier raw -)
{
    list /Volumes/Backups "" ""
    diskutil apfs listSnapshots "$volume" | sed -n 's/.*Name: *com.apple.TimeMachine.\(.*\).backup$/\1/p' | while read -r when; do
        sudo mount_apfs -o rdonly -s "com.apple.TimeMachine.$when.backup" "/dev/$volume" "$W/state"
        list "$W/state" "/Time Machine/$when" "/$when.backup"
        sudo umount "$W/state"
    done
} | LC_ALL=C sort > "$out/apfs-time.txt"
sudo tmutil removedestination "$(tmutil destinationinfo | awk '/^ID/ { print $3 }')"
sudo diskutil unmountDisk force "${volume%s1}"
hdiutil detach "$dev"
# The partition behind the small one of the firmware
dd if="$out/disk.img" of="$out/time.img" bs=4096 skip=51205
rm "$out/disk.img"
