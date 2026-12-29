# Runs inside the machines of tests/os-check.sh, started by /bin/init (check.toml), as root.
# It says to the kernel's log, which is on COM1, what comes of everything.

say() { echo "test: $*" > /dev/kmsg; }
# told <what> <command...>: say all its lines in one, and its exit code. A line of the log has
# room for 1000 bytes, so the last two of them come once more by themselves.
told() {
    local what="$1" code
    shift
    "$@" > /dev/shm/out 2>&1
    code=$?
    say "$what: $(grep -v '^$' /dev/shm/out | tr '\n' '|' | cut -c 1-900) ($code)"
    say "$what, at the end: $(grep -v '^$' /dev/shm/out | tail -n 2 | tr '\n' '|') ($code)"
}

if [ "$(cat /check/which)" = whole ]; then
    # Others go on writing while the disk is checked.
    (while [ ! -e /dev/shm/enough ]; do
        cp /data/std/time.omg /data/copy
        mv /data/copy /data/other
        rm /data/other
    done) &
    told "which" fsck --list
    told "nothing to tell" cat /proc/fs/omgfs
    told "whole" fsck
    told "quick" fsck -q
    told "whole again" fsck
    held=$(echo /sys/block/*/*/held)
    exec 5< "$held"
    told "two" fsck
    exec 5<&-
    touch /dev/shm/enough
    wait
    exec 4> /data/open
    echo one >&4
    told "in use" mount -o remount,ro /
    told "by force" mount -o remount,ro,force /
    echo two >&4 2> /dev/null; say "nobody writes: $?"
    told "touch" touch /data/new
    say "it is there: $(cat /data/open)"
    told "again" mount -o remount,rw /
    echo three >&4
    exec 4>&-
    told "touch again" touch /data/new
    say "it goes on: $(echo $(cat /data/open))"
    told "nothing there" mount -o remount,ro /data
    told "whole at the end" fsck
    poweroff
elif [ "$(cat /check/which)" = newest ]; then
    told "nothing can be written" touch /data/new
    told "tell the desktop" cat /proc/fs/omgfs
    # There is no /run, so nobody can tell init to do it.
    echo o > /proc/sysrq-trigger
elif [ "$(cat /check/which)" = bits ]; then
    if [ ! -e /var/log/fsck.txt ]; then
        told "nothing can be written" touch /data/new
        say "it starts again"
        fsck -y > /dev/shm/mended 2>&1
        say "mended: $(tail -n 1 /dev/shm/mended) ($?)"
        sleep 100
    else
        told "touch" touch /data/new
        told "now it is whole" fsck
        poweroff
    fi
elif [ ! -e /var/log/fsck.txt ]; then
    say "the kernel says: $(dmesg | grep -c 'admin fsck')"
    told "tell the desktop" cat /proc/fs/omgfs
    told "another disk" fsck sdb
    told "mend another disk" fsck -y sdb
    told "another disk is whole" fsck sdb
    mkdir -p /mnt
    told "mount it" mount /dev/sdb1 /mnt
    told "read it" cat /mnt/data/small
    told "tell of both" cat /proc/fs/omgfs
    told "while it is mounted" fsck sdb1
    umount /mnt
    told "hurt" fsck
    echo n | fsck --mend > /dev/shm/no 2>&1
    say "no: $(tail -n 1 /dev/shm/no) ($?)"
    say "it starts again"
    # Said is what it says until the end, so nothing may stand in between.
    fsck -y > /dev/shm/mended 2>&1
    say "mended: $(tail -n 1 /dev/shm/mended) ($?)"
    sleep 100
else
    say "in the log: $(grep -c . /var/log/fsck.txt) $(head -n 1 /var/log/fsck.txt | cut -c 1-24)"
    told "after that" fsck
    told "read what is damaged" sh -c 'cat /data/photo > /dev/null'
    rm /data/photo
    told "still something to tell" cat /proc/fs/omgfs
    told "without it" fsck
    told "nothing to tell any more" cat /proc/fs/omgfs
    told "and again" fsck
    say "found: $(ls /lost+found | wc -l)"
    poweroff
fi
