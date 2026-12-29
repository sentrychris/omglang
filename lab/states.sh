# states.sh WORK OUT: older states that macOS itself has made
W=$1 OUT=$2; set -x
store=$(diskutil info -plist / | plutil -extract APFSPhysicalStores.0.APFSPhysicalStore raw -)
size=$(diskutil info -plist "$store" | plutil -extract Size raw -)
name=$(diskutil info -plist / | plutil -extract VolumeName raw -)
mount | head -3; diskutil apfs listSnapshots /
sudo "$W/system" states "/dev/$store" "$size" "$name"
s=$(diskutil apfs listSnapshots / | sed -n 's/.*Name: *//p' | head -1)
for what in /usr/bin /usr/share /System/Library/CoreServices /System/Library/Fonts; do sudo "$W/system" compare "/dev/$store" "$size" "$name" "$what" "" "$s"; done
# the service that makes backups is switched off on these machines
sudo launchctl print-disabled system | grep -i "backup\|timemachine"; ls /System/Library/LaunchDaemons | grep -i backup
for i in com.apple.backupd com.apple.backupd-helper; do sudo launchctl print system/$i | head -5; sudo launchctl enable system/$i; sudo launchctl bootstrap system /System/Library/LaunchDaemons/$i.plist; done
sudo tmutil enable; sleep 3; sudo tmutil localsnapshot; tmutil listlocalsnapshots /System/Volumes/Data
if tmutil listlocalsnapshots /System/Volumes/Data | grep -q com.apple; then echo "=== it works"; fi
tmutil listlocalsnapshots /System/Volumes/Data | grep -q com.apple || exit 0
data=$(diskutil info -plist /System/Volumes/Data | plutil -extract VolumeName raw -)
sudo mkdir -p /usr/local/states/deep; seq 100000 | sudo tee /usr/local/states/numbers > /dev/null; echo one | sudo tee /usr/local/states/deep/one; sync
sudo tmutil localsnapshot; sudo rm /usr/local/states/deep/one; seq 300 | sudo tee /usr/local/states/numbers > /dev/null; echo two | sudo tee /usr/local/states/two; sync; sleep 3
diskutil apfs listSnapshots /System/Volumes/Data; sudo "$W/system" states "/dev/$store" "$size" "$data"
s=$(tmutil listlocalsnapshots /System/Volumes/Data | grep com.apple.TimeMachine | tail -1); mkdir -p "$W/s"
sudo mount_apfs -o rdonly -s "$s" /System/Volumes/Data "$W/s"; ls -R "$W/s/usr/local/states"
sudo "$W/system" compare "/dev/$store" "$size" "$data" /usr/local "$W/s" "$s"
sudo "$W/system" compare "/dev/$store" "$size" "$data" /usr/local /System/Volumes/Data
sudo umount "$W/s"
mkfile -n 6g "$W/time.img"; dev=$(hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage "$W/time.img" | head -1 | awk '{print $1}'); diskutil partitionDisk "$dev" GPT APFS Backups 100%; sleep 2
mkdir -p ~/Documents/letters; echo one > ~/Documents/letters/one; seq 2000 > ~/Documents/letters/numbers
for p in /Applications /Library /opt /private /usr /cores /Users/Shared $(ls -d ~/* ~/.[a-z]* | grep -v Documents); do sudo tmutil addexclusion -p "$p"; done > /dev/null
limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
sudo tmutil setdestination /Volumes/Backups; tmutil destinationinfo
limit 300 sudo tmutil startbackup --block; rm ~/Documents/letters/one; seq 9 > ~/Documents/letters/numbers; sleep 61
limit 200 sudo tmutil startbackup --block; sudo tmutil status; sudo tmutil listbackups
c=$(diskutil list "$dev" | grep -o "Container disk[0-9]*" | awk '{print $2}'); diskutil apfs listSnapshots "${c}s1"; ls -la /Volumes/Backups /Volumes/.timemachine/*/*
sudo diskutil unmountDisk force "$c"; hdiutil detach "$dev"; gzip -9 -n < "$W/time.img" > "$OUT/time.img.gz"; ls -la "$OUT/time.img.gz"
