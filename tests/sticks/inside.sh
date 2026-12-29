# Runs inside the machine of tests/os-sticks.sh, started by /bin/init (inside.toml), as
# root, beside tests/os-system/inside.sh. It says to the kernel's log, which is on COM1,
# how far things are. /tmp/said-ada has what the bar and the messages show, and
# /tmp/said-sticks what the window for sticks does, as a screen reader would read it.

[ ! -e /home/ada/letters ] || exec /bin/sh /check/writing.sh        # the second start
say() { echo "test: sticks: $*" > /dev/kmsg; echo "sticks: $*" > /tmp/word; }
until_said() { until grep -q -e "$1" "/tmp/said-$2" 2> /dev/null; do sleep 0.2; done; }

until_said 'An encrypted USB stick' ada
say "a message"
until grep -q ' /media/Windows' /proc/mounts; do sleep 0.2; done
where=$(sed -n 's/^[^ ]* \(\/media\/Windows[^ ]*\) .*/\1/p' /proc/mounts | sed 's/\\040/ /g')
/check/as 1001 1001 100 /bin/cat "$where/a/hello.txt" > /dev/null 2>&1 && others="others" || others="nobody else"
say "files of Windows, $(/check/as 1000 1000 27,29 /bin/cat "$where/a/hello.txt") for Ada and $others"
until_said 'What is the password of sdb1?' sticks
until_said 'button "USB sticks".*\[pressed\]' ada        # it gets the keys now
say "a question"
until_said 'That is not the password' sticks
say "refused"
until [ -d /media/LOCKED ]; do sleep 0.2; done
until ps -e -o comm= | grep -q -x files; do sleep 0.2; done
until /check/as 1000 1000 27,29 /bin/sh -c 'echo "from Ada" > /media/LOCKED/ada.txt' 2> /dev/null; do sleep 0.2; done
ada() { /check/as 1000 1000 27,29 "$@"; }
# The window that asked for the password had a list, too.
while ps -e -o comm= | grep -q -x sticks; do sleep 0.2; done
rm -f /tmp/said-sticks
ada /bin/sh -c 'mkdir -p /home/ada/letters; echo "Dear bank" > /home/ada/letters/bank.txt'
until_said 'button "LOCKED - Files".*\[pressed\]' ada     # it would close the launcher
say "its files"
until_said 'dialog "Open a disk of this computer"' files
say "a question about the disk"
until_said 'dialog "This disk is encrypted"' files
say "a question of Windows"
until grep -q '^/dev/vda /media/' /proc/mounts; do sleep 0.2; done
where=$(sed -n 's/^\/dev\/vda \([^ ]*\) .*/\1/p' /proc/mounts | sed 's/\\040/ /g')
/check/as 1001 1001 100 /bin/cat "$where/a/hello.txt" > /dev/null 2>&1 && others="others" || others="nobody else"
until_said "button \"$(basename "$where") - Files\".*\[pressed\]" ada
until_said 'Windows is only asleep' files
[ "$(/check/as 1000 1000 27,29 /bin/cat "$where/a/hello.txt")" = hello ] && say "files of the disk, for Ada and $others"
until_said 'An encrypted USB stick' ada
say "another message"
until_said 'What is the password of sde?' sticks
until_said 'button "USB sticks".*\[pressed\]' ada
say "another question"
until grep -q '^/dev/sde /media/' /proc/mounts; do sleep 0.2; done
where=$(sed -n 's/^\/dev\/sde \([^ ]*\) .*/\1/p' /proc/mounts | sed 's/\\040/ /g')
/check/as 1001 1001 100 /bin/cat "$where/a/hello.txt" > /dev/null 2>&1 && others="others" || others="nobody else"
until_said "button \"$(basename "$where") - Files\".*\[pressed\]" ada
# The next window for sticks has not said anything yet.
while ps -e -o comm= | grep -q -x sticks; do sleep 0.2; done
rm -f /tmp/said-sticks
[ "$(/check/as 1000 1000 27,29 /bin/cat "$where/a/hello.txt")" = hello ] && say "files of the other one, for Ada and $others"
until_said 'textbox "Search" \[focused\]' ada
say "the launcher"
until_said 'LOCKED: no backup yet.*\[selected\]' backup
until_said 'button "Backups".*\[pressed\]' ada
say "the window for backups"
until_said 'dialog "The backup is made"' backup
say "a backup"
until grep -q LOCKED /home/ada/.config/omg-backup.json 2> /dev/null; do sleep 0.2; done
say "by itself from now on"
until_said 'QEMU HARDDISK, 67 MB' sticks
until_said 'button "USB sticks".*\[pressed\]' ada
say "all sticks"
until_said 'option ".*QEMU HARDDISK, 67 MB.*\[selected\]' sticks
say "chosen"
until_said 'dialog "Erase this stick?"' sticks
say "erase"
until_said 'dialog "The stick is ready"' sticks
say "ready"
until /check/as 1000 1000 27,29 /bin/sh -c 'echo "a secret" > /media/secret/ada.txt' 2> /dev/null; do sleep 0.2; done
# One that turns up: the desktop makes a new version in it.
ada /bin/env HOME=/home/ada /bin/omg-backup save /media/secret/passing /home/ada/letters > /dev/null
id=$(sed 's/.*"id": *"\([0-9a-f]*\)".*/\1/' /media/secret/passing/backup.json)
ada /bin/sh -c "echo '{\"auto\": [{\"dir\": \"/media/secret/letters\", \"id\": \"$id\"}]}' > /home/ada/.config/omg-backup.json"
sleep 5
ada /bin/mv /media/secret/passing /media/secret/letters
until_said 'The backup is made' ada
say "written, and $(ls /media/secret/letters/versions | wc -l) versions"
until_said 'dialog "The stick can be pulled out now"' sticks
say "ejected, and $(grep -c ' /media/' /proc/mounts) with $(grep -c crypt /proc/crypt) left"
# Whoever comes next has to say the password again, also when something still uses a file.
exec 3< /media/LOCKED/ada.txt
umount /media/LOCKED 2> /dev/null || say "in use"
printf 'open sesame\nclose sesame\nclose sesame\n' | omg-sticks password sdb1 | grep -q 'is changed' && say "another password"
until grep -q 'ada has logged out' /var/log/desktop.log; do sleep 0.2; done
while grep -q crypt /proc/crypt || grep -q ' /media/' /proc/mounts; do sleep 0.2; done
say "closed, and $(grep -c ' /media/' /proc/mounts) left"
