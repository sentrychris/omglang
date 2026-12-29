# Runs inside the machines of trial.sh, started by /bin/init (inside.toml), as root. It says
# to the kernel's log, which is on COM1, what the windows show and how far it is. What it
# has to do is in /check/phase.

say() { echo "test: $*" > /dev/kmsg; }
ada() { /check/as 1000 1000 27,29 "$@"; }

# show <name>: what this window says, as a screen reader would, each time that it changes
show() {
    while :; do
        if [ -e "/tmp/said-$1" ] && ! cmp -s "/tmp/said-$1" "/tmp/shown-$1"; then
            cp "/tmp/said-$1" "/tmp/shown-$1"
            echo "look-begin $1" > /dev/kmsg
            while IFS= read -r line; do echo "look $1: $line" > /dev/kmsg; done < "/tmp/shown-$1"
            echo "look-end $1" > /dev/kmsg
        fi
        sleep 0.5
    done
}
until_bar() { until grep -q -e "$1" /tmp/said-ada 2> /dev/null; do sleep 0.5; done; }

# snapshot: every file that a person or the settings of this computer own, with its
# checksum, its rights and its owner
snapshot() {
    for place in /home /etc /root /opt /var/lib /var/spool; do
        [ -d $place ] || continue
        find $place -type f -exec sha256sum {} +
        find $place -exec stat -c '%F %a %u %g %n' {} +
        find $place -type l -exec readlink {} +
    done 2> /dev/null | sort
}

phase=$(cat /check/phase)
say "phase $phase"
if [ "$phase" = after ]; then
    snapshot > /check/after
    # What was there and is not, or not as it was (<), and what is new (>)
    diff /check/before /check/after | grep '^[<>]' > /check/changed
    say "files before: $(wc -l < /check/before), lines that differ: $(wc -l < /check/changed)"
    while IFS= read -r line; do say "differs $line"; done < /check/changed
    say compared
    # A new version adds users for its services, and may write its list of networks anew.
    for file in etc/passwd etc/group var/lib/wifi/networks.json; do
        diff /check/was/${file##*/} /$file | grep '^[<>]' | while IFS= read -r line; do say "inside ${file##*/} $line"; done
    done
    say "compared inside"
fi
show desktop &
show ada &
[ "$phase" != stick ] || show installer &

say "build $(sed -n 's/^BUILD_ID=//p' /usr/lib/os-release)"
[ "$phase" != stick ] || exit 0

until_bar 'button "Programs"'
say desktop
say "name $(cat /etc/hostname), zone $(cat /etc/timezone), who $(ls /home)"
case $phase in
    use)
        echo "a good password" | omg-wifi join Home > /check/wifi 2>&1
        say "wifi exit $? $(head -n 1 /check/wifi)"
        until_bar 'button "Wi-Fi" = Home'
        say joined
        ada /bin/sh -c 'cd /home/ada && umask 022 && mkdir -p Documents/deep Pictures &&
            echo "Dear Bob" > "Documents/to Bob.txt" && chmod 600 "Documents/to Bob.txt" &&
            head -c 30000000 /dev/urandom > Documents/deep/film.bin && ln -s "to Bob.txt" Documents/letter &&
            cp Documents/deep/film.bin Pictures/copy.bin && echo "0 5 1 1 * echo early" | crontab -' > /check/files 2>&1
        say "files exit $?"
        # The settings have written what they want to by then.
        sleep 20
        snapshot > /check/before
        mkdir -p /check/was
        cp /etc/passwd /etc/group /var/lib/wifi/networks.json /check/was
        sync
        say "kept $(wc -l < /check/before)"
        ;;
    after)
        until_bar 'button "Wi-Fi" = Home'
        say "joined again"
        say "letter: $(ada /bin/cat '/home/ada/Documents/letter')"
        say "crontab: $(ada /bin/crontab -l)"
        cmp /home/ada/Documents/deep/film.bin /home/ada/Pictures/copy.bin && say "film whole"
        omg-update 2>&1 | while IFS= read -r line; do say "update: $line"; done
        omg-start 2>&1 | while IFS= read -r line; do say "start: $line"; done
        omg-update --back 2>&1 | while IFS= read -r line; do say "back: $line"; done
        ;;
    # The version before, and then the new one once more
    other)
        until_bar 'button "Wi-Fi" = Home'
        say "joined again"
        say "letter: $(ada /bin/cat '/home/ada/Documents/letter')"
        omg-update --back 2>&1 | while IFS= read -r line; do say "back: $line"; done
        ;;
esac
say "all done"
sleep 2
poweroff
