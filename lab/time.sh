# time.sh WORK OUT: a disk of Time Machine with two backups of next to nothing
W=$1 OUT=$2; set -x
for i in com.apple.backupd com.apple.backupd-helper; do sudo launchctl enable system/$i; sudo launchctl bootstrap system /System/Library/LaunchDaemons/$i.plist; done
sudo tmutil enable
mkfile -n 6g "$W/time.img"; dev=$(hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$W/time.img" | head -1 | awk '{print $1}'); diskutil partitionDisk "$dev" GPT APFS Backups 100%; sleep 2
mkdir -p ~/Documents/letters; echo one > ~/Documents/letters/one; seq 2000 > ~/Documents/letters/numbers; echo three > ~/Documents/größe.txt; ln -s letters/one ~/Documents/link; ls -la /System/Volumes/Data
{ ls -d /System/Volumes/Data/* /System/Volumes/Data/.[a-zA-Z]* | grep -v /Users; ls -d /usr/local /opt /sw /Applications /Library /private /cores /Users/Shared ~/* ~/.[a-zA-Z]* | grep -v Documents; } > "$W/not"
set +x; while read -r p; do sudo tmutil addexclusion -p "$p"; case $p in /System/*|/Users/*) ;; *) sudo tmutil addexclusion -p "/System/Volumes/Data$p" ;; esac; done < "$W/not"; set -x
sudo tmutil setdestination /Volumes/Backups
backup() {
    sudo tmutil startbackup; for i in $(seq 60); do sleep 5; tmutil status | grep -q "Running = 0" && break; done; tmutil status | grep -i "running\|percent\|phase\|total"
}
backup; rm ~/Documents/letters/one; seq 9 > ~/Documents/letters/numbers; echo four > ~/Documents/letters/four; sleep 5; backup
sudo tmutil listbackups; c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}'); diskutil apfs listSnapshots "${c}s1"; ls -la /Volumes/Backups; mount | grep -i time
mkdir -p "$W/s"
diskutil apfs listSnapshots "${c}s1" | sed -n 's/.*Name: *//p' | while read -r s; do sudo mount_apfs -o rdonly -s "$s" "/dev/${c}s1" "$W/s"; ls -la "$W/s"; sudo "$W/ft" tree "$W/s" > "$OUT/time-$s.txt"; sudo umount "$W/s"; done
sudo "$W/ft" tree /Volumes/Backups > "$OUT/time.txt"
sudo tmutil removedestination "$(tmutil destinationinfo | awk '/^ID/ {print $3}')"
sudo diskutil unmountDisk force "$c"; hdiutil detach "$dev"; gzip -9 -n < "$W/time.img" > "$OUT/time.img.gz"; ls -la "$OUT"; [ "$(stat -f %z "$OUT/time.img.gz")" -lt 150000000 ] || rm "$OUT/time.img.gz"
