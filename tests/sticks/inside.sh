# Runs inside the machine of tests/os-sticks.sh, started by /bin/init (inside.toml), as
# root, beside tests/os-system/inside.sh. It says to the kernel's log, which is on COM1,
# how far things are. /tmp/said-ada has what the bar and the messages show, and
# /tmp/said-sticks what the window for sticks does, as a screen reader would read it.

say() { echo "test: sticks: $*" > /dev/kmsg; }
until_said() { until grep -q -e "$1" "/tmp/said-$2" 2> /dev/null; do sleep 0.2; done; }

until_said 'An encrypted USB stick' ada
say "a message"
until_said 'What is the password of sdb1?' sticks
until_said 'button "USB sticks".*\[open\]' ada           # it gets the keys now
say "a question"
until_said 'That is not the password' sticks
say "refused"
until [ -d /media/LOCKED ]; do sleep 0.2; done
until ps -e -o comm= | grep -q -x files; do sleep 0.2; done
until /check/as 1000 1000 27,29 /bin/sh -c 'echo "from Ada" > /media/LOCKED/ada.txt' 2> /dev/null; do sleep 0.2; done
said=$(wc -c < /tmp/said-ada)
say "its files"
until_said 'QEMU HARDDISK, 67 MB' sticks
# There was one before, for the question. This one has to get the keys.
until tail -c "+$said" /tmp/said-ada | grep -q 'button "USB sticks".*\[open\]'; do sleep 0.2; done
say "the window"
until_said 'option ".*QEMU HARDDISK, 67 MB.*\[selected\]' sticks
say "chosen"
until_said 'dialog "Erase this stick?"' sticks
say "erase"
until_said 'dialog "The stick is ready"' sticks
say "ready"
until /check/as 1000 1000 27,29 /bin/sh -c 'echo "a secret" > /media/secret/ada.txt' 2> /dev/null; do sleep 0.2; done
say "written"
until_said 'dialog "The stick can be pulled out now"' sticks
say "ejected, and $(grep -c ' /media/' /proc/mounts) with $(grep -c crypt /proc/crypt) left"
# Whoever comes next has to say the password again, also when something still uses a file.
exec 3< /media/LOCKED/ada.txt
umount /media/LOCKED 2> /dev/null || say "in use"
printf 'open sesame\nclose sesame\nclose sesame\n' | omg-sticks password sdb1 | grep -q 'is changed' && say "another password"
until grep -q 'ada has logged out' /var/log/desktop.log; do sleep 0.2; done
while grep -q crypt /proc/crypt; do sleep 0.2; done
say "closed, and $(grep -c ' /media/' /proc/mounts) left"
