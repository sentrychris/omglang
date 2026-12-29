# Runs inside the machine of tests/os-sticks.sh when it starts for the second time, instead of
# the rest of inside.sh. A stick has files of Linux and a disk of the computer some of Windows, which
# Ada wants to change. Windows has encrypted the disk.

say() { echo "test: writing: $*" > /dev/kmsg; echo "writing: $*" > /tmp/word; }
until_said() { until grep -q -e "$1" "/tmp/said-$2" 2> /dev/null; do sleep 0.2; done; }
ada() { /check/as 1000 1000 27,29 "$@"; }
# where <device> <ro|rw>: the directory of a disk, when it is there like that
where() { sed -n "s/^\/dev\/$1 \([^ ]*\) fuse.omg-[a-z]* $2,.*/\1/p" /proc/mounts | sed 's/\\040/ /g'; }
until_there() { until [ -n "$(where "$1" "$2")" ]; do sleep 0.2; done; where "$1" "$2"; }
nobody_else() { /check/as 1001 1001 100 /bin/sh -c "echo no > '$1/no.txt'" 2> /dev/null && echo others || echo nobody else; }

stick=$(until_there sdb ro)
until_said 'button "Programs"' ada
ada /bin/sh -c "echo no > '$stick/no.txt'" 2> /dev/null || say "a stick to be read"
until_said 'textbox "Search" \[focused\]' ada
say "the launcher"
until_said 'button ".* - Files".*\[pressed\]' ada
say "files"
until_said 'menuitem "Allow changes..."' files
say "a menu"
until_said 'dialog "Allow changes on Linux' files
say "a question"
stick=$(until_there sdb rw)
until_said "button \"$(basename "$stick") - Files\".*\[pressed\]" ada
ada /bin/sh -c "echo 'from Ada' > '$stick/ada.txt'" && say "written, by Ada and $(nobody_else "$stick")"
rm -f /tmp/said-files
until_said 'menuitem "Eject"' files
grep -q 'Allow changes' /tmp/said-files || say "another menu"
until_said 'can be pulled out now"' files
[ -z "$(where sdb r.)" ] && say "ejected"
until_said 'dialog "Open a disk of this computer"' files
say "her password"
until_said 'dialog "This disk is encrypted"' files
say "that of the disk"
disk=$(until_there vda ro)
until_said "button \"$(basename "$disk") - Files\".*\[pressed\]" ada
ada /bin/sh -c "echo no > '$disk/no.txt'" 2> /dev/null || say "a disk to be read"
rm -f /tmp/said-files
until_said 'menuitem "Allow changes..."' files
say "a menu for the disk"
until_said 'dialog "Allow changes on Windows' files
say "a question about the disk"
until_said 'dialog "Allow changes on a disk of this computer"' files
say "her password again"
until_said 'dialog "This disk is encrypted"' files
say "and that of the disk"
disk=$(until_there vda rw)
until_said "button \"$(basename "$disk") - Files\".*\[pressed\]" ada
ada /bin/sh -c "echo 'before she left' > '$disk/a/from Ada.txt'" && say "written to the disk, by Ada and $(nobody_else "$disk")"
until grep -q 'ada has logged out' /var/log/desktop.log; do sleep 0.2; done
while grep -q ' /media/' /proc/mounts; do sleep 0.2; done
say "closed"
sleep 2
echo secret | omg-mount --write --input /dev/vda > /dev/null
say "to the end"
echo "at the last moment" > "$(where vda rw)/last.txt"
poweroff
