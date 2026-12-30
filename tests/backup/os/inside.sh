# Runs inside the machine of tests/os-backup.sh, started by /bin/init (check.toml), as
# root. It says to the kernel's log, which is on COM1, how far things are.

say() { echo "test: $*" > /dev/kmsg; }
# told <what> <command...>: say its last line, and its exit code
told() {
    local what="$1" code
    shift
    "$@" > /tmp/out 2>&1
    code=$?
    say "$what: $(tail -n 1 /tmp/out) ($code)"
}

mkdir -p /tmp
for stick in SMALL little; do
    until [ -d "/media/$stick" ]; do sleep 0.2; done
    told "$stick first" omg-backup save "/media/$stick/backup" /data
done

# A new version, and the stick is pulled out while it is written.
cp /check/more /data/more
omg-backup save /media/little/backup > /tmp/pulled 2>&1 &
until [ "$(cat /media/little/backup/pieces/*.part 2> /dev/null | wc -c)" -gt 1000000 ]; do sleep 0.1; done
say "pull it out"
wait $!
say "pulled out: $(tail -n 1 /tmp/pulled) ($?)"
while [ -d /media/little/backup ]; do sleep 0.2; done
say "plug it in"
until [ -d /media/little/backup ]; do sleep 0.2; done
told "check after that" omg-backup check /media/little/backup
omg-backup list /media/little/backup > /tmp/list
say "versions after that: $(wc -l < /tmp/list)"
told "again" omg-backup save /media/little/backup
rm -r /data/more /data/texts
told "give back" omg-backup restore /media/little/backup
told "the same" cmp /check/more /data/more

# A stick with too little room.
cat /check/more /check/more /check/more /check/more > /data/much
cat /data/much | tr 'a-z' 'b-za' > /data/muchmore
told "full" omg-backup save /media/SMALL/backup
told "check when it is full" omg-backup check /media/SMALL/backup
rm /data/much /data/muchmore /data/photo
told "give back when it is full" omg-backup restore /media/SMALL/backup /data/photo
told "with room again" omg-backup save /media/SMALL/backup
for stick in SMALL little; do umount "/media/$stick"; done
poweroff
