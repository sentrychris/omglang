# Runs inside the machine, started by /bin/init (check.toml), as root. What
# it says to the kernel's log appears on COM1, where tests/os-system.sh waits
# for it and then presses keys. /tmp/said-desktop has what the login screen
# shows and /tmp/said-ada what the bar and the launcher do, as a screen
# reader would read them: [open] is the window that gets the keys.

said=/tmp/said-ada
say() { echo "test: $*" > /dev/kmsg; echo "$*" > /tmp/word; }
until_said() { until grep -q -e "$1" $said 2> /dev/null; do sleep 0.2; done; }
# and what the window that is about, $window, says itself
until_window() { until grep -q -e "$1" $window 2> /dev/null; do sleep 0.2; done; }
# As Ada, who can hear and make sounds
ada() { /check/as 1000 1000 27,29 "$@"; }

# When nothing has got further for 40 seconds, say what there is to see: of a machine
# on GitHub nobody gets to know more than that.
look() {
    echo "nothing new since \"$1\". What runs:"
    ps -e -o pid,ppid,stat,user,comm
    ls -l /home/ada /home/ada/Pictures
    echo "On the screen:"
    tail -c 1500 $said
    # What the window that this is about has said (also in tests/sticks and tests/installer)
    for more in /tmp/said-ada-locked /tmp/said-sticks /tmp/said-files /tmp/said-installer /tmp/said-documents /tmp/said-writer /tmp/said-sheets /tmp/said-films /tmp/said-software /tmp/said-settings /tmp/said-planned /tmp/said-mail /tmp/said-calendar /tmp/said-contacts; do
        [ -e $more ] && echo "$more:" && tail -c 1500 $more
    done
    tail -n 5 /var/log/desktop.log
    echo "That was it."
}
{
    before=; same=0
    while sleep 5; do
        word=$(cat /tmp/word 2> /dev/null)
        same=$((same + 1))
        [ "$word" = "$before" ] || same=0
        before=$word
        [ $same != 8 ] || look "$word" 2>&1 | while IFS= read -r line; do echo "look: $line" > /dev/kmsg; done
    done
} &

again=
if [ -e /home/ada/note.txt ]; then
    # The second start.
    again=yes
    say "note: $(head -n 1 /home/ada/note.txt)"
fi

until grep -q -e 'dialog "Welcome"' -e 'textbox "Password" \[focused\]' /tmp/said-desktop 2> /dev/null; do sleep 0.2; done
ls -ld "/media/ADAS_STICK" > /check/stick 2> /dev/null
say login

until_said 'button "Programs"'
say desktop
if [ -n "$again" ]; then
    until_said 'button "Volume" = 90%'
    say softer
    # How full the battery is: a byte of the second serial port (tests/power/qemu.asl).
    printf '\120' | dd of=/dev/port bs=1 seek=767 conv=notrunc 2> /dev/null
    until_said 'button "Battery" = 80%'
    say battery
    # The password of her mails opened with her own, so nobody is asked for it.
    mails() { ada /bin/env XDG_RUNTIME_DIR=/run/user/1000 mail "$@" < /dev/null 2>&1; }
    echo "Written in a terminal" | ada /bin/env XDG_RUNTIME_DIR=/run/user/1000 mail -s "after the restart" ada@example.org > /check/mails 2>&1
    until mails -F | grep -q "after the restart"; do sleep 1; done
    mails | sed 's/  */ /g; s/[0-9][0-9]:[0-9][0-9]/TIME/' >> /check/mails
    say mails
    # A key of the notebook makes the screen darker, and then Ada wants it otherwise. She asks
    # the login service, as her bar does.
    until_said 'button "Brightness" = 100%'
    printf '\004' | dd of=/dev/port bs=1 seek=1007 conv=notrunc 2> /dev/null
    until_said 'button "Brightness" = 75%'
    echo '{"do": "light", "to": 40}' | ada /bin/nc -w 2 -U /run/login/1000 > /check/light 2>&1
    until_said 'button "Brightness" = 40%'
    say brightness
    # She records, and as long as she does the bar says so. Somebody who is not at the computer
    # hears nothing, even with the rights to play sounds, and neither past the sound server.
    export PULSE_SERVER=unix:/run/pulse/native
    ada /bin/record --time 3 /tmp/ada.wav > /check/recorded 2>&1 &
    recording=$!
    until_said 'button "The microphone is on" = record: /tmp/ada.wav'
    {
        /check/as 1001 1001 29 /bin/record --time 1 /tmp/other.wav 2>&1
        /check/as 1001 1001 29 /bin/head -c 4 /dev/dsp 2>&1
    } > /check/overheard
    wait $recording
    unset PULSE_SERVER
    while grep -q microphone $said; do sleep 0.2; done
    say recorded
    ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 /bin/omg-agenda sync > /check/sync 2>&1
    say dates
    # Who sits at the computer may join a wireless network. It is there again after a rest.
    until_said 'button "Wi-Fi"'
    echo "a good password" | ada /bin/omg-wifi join Home > /check/wifi 2>&1
    until_said 'button "Wi-Fi" = Home'
    say joined
    # In the settings she lets others log in, which the firewall has to know too, and gives the
    # computer another name. For both she is asked for her password once.
    window=/tmp/said-settings
    OMG_LOGIN=/run/login/1000 ada /bin/env OMG_OUTLINE=/tmp/said /bin/settings remote &
    until_window 'switch "Others can log in here" \[unchecked\]'
    # It can say so before it is on the screen, and then the keys go to another window.
    until_said 'button "Settings".*\[pressed\]'
    say settings
    until_window 'textbox "Your password".*\[focused\]'
    say "who are you"
    until_window 'switch "Others can log in here" \[checked\]'
    until [ -s /etc/ssh/ssh_host_ed25519_key.pub ]; do sleep 0.2; done
    say "sshd: $(cat /etc/ssh/ssh_host_ed25519_key.pub)"
    until_window 'textbox "Name".*\[focused\]'
    say "which name"
    until_window 'They call it kitchen.local.'
    { hostname; uname -n; cat /etc/hostname; namesd status | head -n 1; firewall | grep "tcp 22"; } > /check/changed 2>&1
    say changed
    while ps -e -o comm= | grep -q -x settings; do sleep 0.2; done
    # A folder of another computer, which is this one: the login service opens it for her.
    printf '#!/bin/sh\ncase "$1" in *assword*) echo engine ;; *) echo yes ;; esac\n' > /tmp/answer
    chmod 755 /tmp/answer
    folder() { ada /bin/env HOME=/home/ada OMG_LOGIN=/run/login/1000 SSH_ASKPASS=/tmp/answer SSH_ASKPASS_REQUIRE=force omg-folder "$@"; }
    {
        folder open sftp://ada@127.0.0.1/home/ada
        ada /bin/sh -c 'cd /net/127.0.0.1-ada && head -n 1 note.txt && echo "from far" > far.txt && cat /home/ada/far.txt && rm far.txt'
        /check/as 1001 1001 1001 /bin/ls /net/127.0.0.1-ada 2>&1 | grep -q "Permission denied" && echo "not for others"
        folder close /net/127.0.0.1-ada
        ls /net
    } > /check/folder 2>&1
    say folder
    # this ends when the computer is awake again
    omg-power sleep >> /check/wifi 2>&1
    say "sleep exit $?"
    until_said 'button "Wi-Fi" = Home'
    say "joined again"
    # The bar continues to update behind the lock. Wait for the password
    # field itself, then show that keys reach the desktop after unlocking.
    until grep -q 'textbox "Password" \[focused\]' /tmp/said-ada-locked 2> /dev/null; do sleep 0.2; done
    say "password after sleep"
    while ps -e -o comm= | grep -q -x omg-greeter; do sleep 0.2; done
    say "greeter ended"
    until_said 'textbox "Search" = set'
    say "launcher after sleep"
    # The clock was hours slow, and is set. She has not been away for that long,
    # and a message of a minute has not been there for longer. A page counts to 60 in 15
    # seconds meanwhile.
    cat > /check/turns.html << 'PAGE'
<!DOCTYPE html><body><script>
let turns = 0, began = performance.now()
let timer = setInterval(() => {
    if (++turns < 60) return
    clearInterval(timer)
    let took = (performance.now() - began) / 1000
    document.body.textContent = "60 turns " + (took >= 14 && took < 120 ? "in time" : "in " + took + " seconds")
}, 250)
</script>
PAGE
    ada /bin/browser --dump --wait 120000 /check/turns.html > /check/turns 2>&1 &
    page=$!
    ada /bin/env XDG_RUNTIME_DIR=/run/user/1000 notify-send -t 60000 "Still here" >> /check/wifi 2>&1
    until_said 'Still here'
    date -s "@$(($(date +%s) + 7200))" > /dev/null
    sleep 5
    if grep -q 'Still here' $said; then say "message there"; else say "message gone"; fi
    if ps -e -o comm= | grep -q -x omg-greeter; then say "clock set, locked"; else say "clock set, open"; fi
    # Now it is set back. The message goes when its minute is over, and not two hours later.
    date -s "@$(($(date +%s) - 7200))" > /dev/null
    while grep -q 'Still here' $said; do sleep 1; done
    say "message over"
    wait $page
    say "page: $(grep -o '60 turns in[^<]*' /check/turns)"
    exit
fi
echo '* * * * * echo a minute >> ~/minutes' | ada crontab -

# The stick is hers from now on, a second later at most.
if [ -d "/media/ADAS_STICK" ]; then
    until ada /bin/sh -c 'echo "from Ada" > "/media/ADAS_STICK/ada.txt"' 2> /dev/null; do sleep 0.2; done
    ls -ld "/media/ADAS_STICK" >> /check/stick
fi

until_said 'textbox "Search" = \(set\|ins\)'
say launcher

until_said 'button "Settings" \[open\]'
say settings

ada /bin/sh -c 'echo first > /home/ada/note.txt'
ada /bin/printers add "$(cat /check/printer)" Office > /check/printers.out 2>&1
ada /bin/edit /home/ada/note.txt &
until_said 'button "note.txt.*\[open\]'
say editor

until grep -q written /home/ada/note.txt; do sleep 0.2; done
ps -e -o user=,comm= > /check/running
{ namesd status; cat /etc/resolv.conf; } > /check/names 2>&1
ls -l /home /run/user /home/ada/note.txt > /check/owners
say saved
until_said 'button "Print note.txt" \[open\]'
say printing
ada /bin/lp -d Office -t "From Ada" /home/ada/note.txt >> /check/printers.out 2>&1
until ada /bin/lpstat -W completed 2>&1 | grep -q Office-1; do sleep 0.2; done
say printed
until_said 'button "note.txt.*\[pressed\]'
say "printing closed"
until_said 'button "Text editor - Help" \[open\]'
man -f ls > /check/man
say helped
until ls /home/ada/Pictures/*.png > /dev/null 2>&1; do sleep 0.2; done
ls -l /home/ada/Pictures | sed 1d > /check/pictures
cp /home/ada/Pictures/*.png /check/screen.png
say pictured

# The file manager opens a document, which a second process reads.
ada /bin/sh -c 'mkdir /home/ada/Papers; cp /check/paper.pdf /home/ada/Papers'
ada /bin/files /home/ada/Papers &
until_said 'button "Papers.*\[open\]'
say files
until_said 'button "Whales and their songs - Documents".*\[open\]'
ps -e -o user=,comm= | grep documents > /check/reading
say document
while ps -e -o comm= | grep -q -x documents; do sleep 0.2; done
say read
while ps -e -o comm= | grep -q -x files; do sleep 0.2; done

# She fills in a form and saves it, as the same file.
ada /bin/sh -c 'cp /check/form.pdf /home/ada/form.pdf; chmod 640 /home/ada/form.pdf'
ada /bin/env OMG_OUTLINE=/tmp/said /bin/documents /home/ada/form.pdf &
until_said 'button "form.pdf - Documents".*\[open\]'
until grep -q 'This document can be filled in' /tmp/said-documents 2> /dev/null; do sleep 0.2; done
say form
until [ "$(wc -c < /home/ada/form.pdf)" -gt "$(wc -c < /check/form.pdf)" ]; do sleep 0.2; done
ls -l /home/ada | grep form > /check/form
say filled
while ps -e -o comm= | grep -q -x documents; do sleep 0.2; done
say closed

# She writes in a document out of Word and saves it.
ada /bin/cp /check/letter.docx /home/ada/letter.docx
ada /bin/env OMG_OUTLINE=/tmp/said /bin/writer /home/ada/letter.docx &
until_said 'button "letter.docx - Word processor".*\[open\]'
until grep -q 'text "Page 1 of 2"' /tmp/said-writer 2> /dev/null; do sleep 0.2; done
say letter
while cmp -s /check/letter.docx /home/ada/letter.docx; do sleep 0.2; done
say "letter written"
while ps -e -o comm= | grep -q -x writer; do sleep 0.2; done
say "letter closed"

# She adds up what is in a table and saves it.
ada /bin/cp /check/shop.xlsx /home/ada/shop.xlsx
ada /bin/env OMG_OUTLINE=/tmp/said /bin/omg-sheets /home/ada/shop.xlsx &
until_said 'button "shop.xlsx - Spreadsheet".*\[open\]'
until grep -q 'cell "B2 4"' /tmp/said-sheets 2> /dev/null; do sleep 0.2; done
say table
while cmp -s /check/shop.xlsx /home/ada/shop.xlsx; do sleep 0.2; done
say "table written"
while ps -e -o comm= | grep -q -x omg-sheets; do sleep 0.2; done
say "table closed"

# The file manager copies a file, which a second process does, and takes it back.
ada /bin/sh -c 'mkdir /home/ada/Letters; echo "Dear Bob" > "/home/ada/Letters/to Bob.txt"'
ada /bin/env OMG_OUTLINE=/tmp/said /bin/files /home/ada/Letters &
until_said 'button "Letters.*\[open\]'
say letters
until [ -s "/home/ada/Letters/to Bob (2).txt" ]; do sleep 0.2; done
ls -A /home/ada/Letters > /check/letters
# only what is over can be taken back
until [ "$(ps -e -o comm= | grep -c -x files)" = 1 ]; do sleep 0.2; done
sleep 0.5
say copied
until [ ! -e "/home/ada/Letters/to Bob (2).txt" ]; do sleep 0.2; done
ls -A /home/ada/Letters >> /check/letters
say back
# Another program writes on in a file there. The time of the folder says nothing of it, so
# only the kernel can have told.
until grep -q 'cell "9 B"' /tmp/said-files 2> /dev/null; do sleep 0.2; done
ada /bin/sh -c 'echo "I am well" >> "/home/ada/Letters/to Bob.txt"'
until grep -q 'cell "19 B"' /tmp/said-files 2> /dev/null; do sleep 0.2; done
say grown
while ps -e -o comm= | grep -q -x files; do sleep 0.2; done

# In a terminal Ada becomes root, with her password, and stops a program there.
OMG_LOGIN=/run/login/1000 /check/as 1000 1000 27,29 /bin/term &
until_said 'button "/".*\[open\]'
say terminal
until ps -e -o comm= | grep -q -x admin; do sleep 0.2; done
sleep 0.5
say password
until grep -q 'ada runs as root' /var/log/desktop.log; do sleep 0.2; done
sleep 0.5
say root
until ps -e -o user=,comm= | grep -q 'root  *sleep-long'; do sleep 0.2; done
say sleeping
while ps -e -o comm= | grep -q -x admin; do sleep 0.2; done
say "ada again"

# The same small program as in os-boot, this time as Ada. Follow its
# report through the real service, the notification and the Logs window.
ada /check/stopped
until_said 'alert "stopped has ended unexpectedly"'
until_said 'button "Open report"'
say "crash notice"
until_said 'button "Not now" \[focused\]'
say "crash choices"
until_said 'button "Logs" .*\[open\]'
ps -e -o user=,args= | grep '^ada  */bin/logs ' > /check/viewer
for report in /var/log/crash/*-1000-stopped.*.txt; do
    if grep -F -q "logs $report" /check/viewer; then
        ada /bin/grep '^Program:' "$report" > /check/report
        ls -ln "$report" > /check/report-owner
    fi
done
say "crash report"
while ps -e -o comm= | grep -q -x logs; do sleep 0.2; done

# A program that hangs, and then a disk that is nearly full: she is told of
# both. One after the other, because the logo key and M go to the last one.
ada /check/hang Busy 208040 /home/ada/never &
until_said 'button "Busy".*\[open\]'
say hang
until_said 'alert "Busy does not answer"'
say silent
until_said 'button "Wait" \[focused\]'
say asked
until_said 'button "End program" \[focused\]'
say end
while ps -e -o comm= | grep -q -x hang; do sleep 0.2; done
say ended
rest=$(df -B1 --output=avail / | tail -n 1)
ada /bin/sh -c "head -c $((rest - 40000000)) /dev/zero > /home/ada/large"
until_said 'alert "The disk is nearly full"'
grep -A 2 'alert "The disk' $said > /check/disk
rm /home/ada/large
say full

# A program that takes all memory: she is warned, and then hears which one was
# ended. All the others go on.
for name in init omg-login omg-desktop omg-shell soundd settings; do
    echo "$name $(cat "/proc/$(ps -e -o pid=,comm= | awk -v n=$name '$2 == n { print $1; exit }')/oom_score_adj")"
done > /check/ranks
ada /check/eat /home/ada/more &
until_said 'alert "Memory is nearly used up"'
grep -A 2 'alert "Memory' $said > /check/memory
say little
ada touch /home/ada/more
until_said 'alert "eat was ended, as all memory was used up"'
grep -A 2 'alert "eat' $said >> /check/memory
say eaten

# directories of hers, where the disk is and not in memory
ada mkdir /home/ada/files /home/ada/program /home/ada/carried
cd /home/ada/files
ada /bin/sh /check/files.sh > /check/files.out 2> /dev/null
# To a stick and back, which is another sort of disk
if [ -d "/media/ADAS_STICK" ]; then
    cd /home/ada/carried
    ada /bin/sh -c 'umask 077; mkdir -p tree/deep; echo secret > tree/private; echo x > tree/deep/x
umask 022; cp tree/private copy; ls -l copy; cp -r tree /media/ADAS_STICK/copied && echo copied
mv tree /media/ADAS_STICK/moved && echo moved; ls; mv /media/ADAS_STICK/moved back && echo back
cat back/private back/deep/x; ls -A /media/ADAS_STICK' > /check/stick.out 2>&1
fi
say copied
cd /home/ada/program
ada /bin/sh -c 'echo "emit \"compiled here: \" + (6 * 7)" > hello.omg
omg --build hello.omg hello > /dev/null && ./hello' > /check/hello.out
# and one that she gets from a source of packages
HOME=/home/ada PATH=/bin:/home/ada/.local/bin ada /bin/sh -c 'omg-pkg source new source home && omg-pkg new --program hi &&
cd hi && omg-pkg publish ../source && cd .. && omg-pkg source add home source && omg-pkg install hi && hi && omg-pkg installed' > /check/package.out 2>&1
uname -s > /check/uname.out
say compiled

# Then everybody gets it: Ada says her password, in a terminal and in the window.
adas() { HOME=/home/ada PATH=/bin:/opt/bin:/home/ada/.local/bin OMG_LOGIN=/run/login/1000 ada "$@"; }
bobs() { HOME=/tmp PATH=/bin:/opt/bin /check/as 1001 1001 1001 "$@"; }
adas /bin/omg-pkg uninstall hi > /dev/null
TYPIST_MS=90000 adas /check/typist assword engine -- /bin/omg-pkg install --everybody hi > /check/everybody 2>&1
{
    bobs hi
    bobs /bin/omg-pkg uninstall --everybody hi
    bobs /bin/omg-pkg installed --everybody
    ls -l /opt/bin/hi /opt/share/omg-pkg/hi.toml | awk '{ print $1, $3, $4, $NF }'
} > /check/others 2>&1
adas /bin/sh -c 'cd /home/ada/program/hi && sed -i "s/0.1.0/0.2.0/" omg.toml && sed -i "s/Hello/Hello again/" main.omg && omg-pkg publish ../source' > /dev/null 2>&1
adas /bin/env OMG_OUTLINE=/tmp/said /bin/software &
until grep -q 'option "hi"' /tmp/said-software 2> /dev/null; do sleep 0.2; done
# It looks for new versions when it starts. Until that is done, there is nothing to
# update, and Tab passes over the button for looking again.
until grep -q '0\.2\.0' /home/ada/.cache/omg/packages/lists/* 2> /dev/null; do sleep 0.2; done
until grep -q 'button "Look for new programs and versions"$' /tmp/said-software; do sleep 0.2; done
until_said 'button "Software" .*\[pressed\]'
say software
until grep -q 'dialog "Install hi for everybody"' /tmp/said-software; do sleep 0.2; done
say "software password"
until grep -q 'version = "0.2.0"' /opt/share/omg-pkg/hi.toml; do sleep 0.2; done
{ bobs hi; bobs /bin/omg-pkg installed --everybody; } > /check/others-later 2>&1
say "for everybody"
while ps -e -o comm= | grep -q -x software; do sleep 0.2; done

# What is done at set times is done as Ada, and goes on when she logs out. What
# she leaves running herself does not.
ada /bin/sh -c 'umask 027
echo "id -un; pwd; umask; echo \$WORD; echo x > /etc/passwd || echo not who there is" | WORD="one word" at now
echo "until [ -e /tmp/logged-out ]; do sleep 0.2; done; echo still there > ~/still" | at now
crontab -l; crontab -u root -l; ls /var/spool/cron
true' > /check/cron 2>&1
ada /check/sleep-long 888 &
until grep -q "job 1" /var/log/cron/ada.log 2> /dev/null; do sleep 0.2; done
# The window for all of that. She plans a reminder there, for tomorrow, and has it at once as
# well: what runs without a window or a terminal finds her desktop. Then she takes back the
# one for tomorrow.
window=/tmp/said-planned
ada /bin/env OMG_OUTLINE=/tmp/said /bin/planned &
until_window 'row "echo a minute'
until_said 'button "Planned tasks".*\[pressed\]'
say planned
until_window 'textbox "Text".*\[focused\]'
say "a new task"
until_window 'row "Reminder: feed the cat"'
grep ' row "[^C]' $window | sed 's/^ *//' > /check/planned
say reminder
until_said 'alert "feed the cat"'
say reminded
until_window 'dialog "Remove this task?"'
say "to be removed"
while grep -q 'row "Reminder' $window; do sleep 0.2; done
ada /bin/atq >> /check/planned
say removed
while ps -e -o comm= | grep -q -x planned; do sleep 0.2; done
until_said 'alert "feed the cat".*\[focused\]'
say "to the message"
while grep -q 'alert "feed the cat"' $said; do sleep 0.2; done
say "put away"

# What Ada may not do
ada /bin/sh -c '
id
cat /etc/shadow > /dev/null || echo "not the passwords"
echo x > /etc/passwd || echo "not who there is"
echo x > /bin/ls || echo "no program of the system"
ls /run/user/100 > /dev/null || echo "not what the login screen has"
cat /dev/fb0 > /dev/null || echo "not the screen"
kill 1 || echo "not the first program"
service stop desktop > /dev/null || echo "no service"
firewall allow tcp 80 || echo "not who may call this machine"
rm -f /tmp/said-desktop || echo "not the files of others in /tmp"
' > /check/ada.out 2> /check/ada.err

# Who may call this machine, before and after somebody else may
{ firewall && firewall allow tcp 8080 from network && firewall; } > /check/firewall 2>&1

# Two programs at once. The bar has a loudspeaker for them.
until_said 'button "Volume" = 100%'
PULSE_SERVER=unix:/run/pulse/native
export PULSE_SERVER
ada /check/pattern play low 144000 > /check/low.out &
low=$!
sleep 0.3
ada /check/pattern play high 96000 > /check/high.out &
high=$!
# as soon as it knows both: how long they take to start depends on the machine
tries=0
until ada /bin/volume > /check/volumes; [ "$(grep -c pattern /check/volumes)" = 2 ] || [ $tries = 40 ]; do
    tries=$((tries + 1))
    sleep 0.1
done
wait $low
low_status=$?
wait $high
echo "$low_status $?" > /check/players
say heard

# The music player: three files that are one pattern. Then longer ones, and
# the keys for music, which the shell of her desktop hears.
music() { ada /bin/sh -c 'HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 /bin/music "$@"' music "$@"; }
# It says once what there is instead, or nobody could tell from the log.
until_music() {
    tries=0
    until [ "$(music --status | cut -d ' ' -f 1,2,4-)" = "$1" ]; do
        sleep 0.2
        tries=$((tries + 1))
        [ $tries = 50 ] && say "the music is not \"$1\" but \"$(music --status 2>&1)\""
    done
}
music --play /check/songs
until_music "paused 1/3 Pattern - Part 1"
music --play /check/silence
until_music "playing 1/3 Silence - Part 1"
say playing
until_music "playing 2/3 Silence - Part 2"
say "next song"
until_music "paused 2/3 Silence - Part 2"
# After three seconds of a song, "the one before" is its own beginning, and a slow computer has
# played as much until it hears the key.
case "$(music --status | cut -d ' ' -f 3)" in
0:0[012]) ;;
*) music --previous ;;
esac
say held
until_music "paused 1/3 Silence - Part 1"
say "song before"
until_music "playing 1/3 Silence - Part 1"
say "plays again"
until_music "paused 1/3 Silence - Part 1"
say stopped
while grep -q 'alert "The disk' $said; do sleep 0.2; done      # it goes when an eighth of the disk is free
volume 50
until_said 'button "Volume" = 50%'
volume 100

# A film, first in its window and then on all of the screen
ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 OMG_OUTLINE=/tmp/said /bin/films /check/film.mkv > /check/film.out 2>&1 &
film=$!
until_said 'button "A small film - Films".*\[open\]'
say film
# The last picture can be on the screen while the sound is still playing.
# At the end Films leaves full screen, so wait for that before pressing F.
until grep -q 'slider "Place in the film" = 0:03' /tmp/said-films 2> /dev/null &&
      grep -q 'button "Play"' /tmp/said-films 2> /dev/null; do sleep 0.2; done
say "playback ended"
wait $film
say "film closed"

# Mails, from a server on the computer outside. She has the password kept, and writes to
# herself.
window=/tmp/said-mail
ada /bin/sh -c 'mkdir -p /home/ada/.config/omg && cp /check/mail.toml /home/ada/.config/omg/mail.toml'
ada /bin/env XDG_RUNTIME_DIR=/run/user/1000 OMG_OUTLINE=/tmp/said /bin/omg-mail &
until_window 'dialog "Password"'
until_window 'checkbox "Keep the password" \[checked\]'
until_said 'button "\(Mail\|Inbox\).*\[pressed\]'
say "mail password"
until_window 'dialog "Is this the right server?"'
say "mail server"
until_window 'status "Up to date"'
until_said 'button "Inbox.*\[pressed\]'
say inbox
until_window 'row "hello"'
say "mail there"
while ps -e -o args= | grep -q '^/bin/omg-mail$'; do sleep 0.2; done
cp /home/ada/.config/omg/mail.toml /check/mail.after
grep -r -l letterbox /home/ada > /check/mail.plain 2> /dev/null
ls -l /home/ada/.local/share/omg/keys.json > /check/keys
say "mail closed"

# What comes in a file reminds her five minutes before it begins, and that is in some seconds.
stamp() { date -u -d "@$1" +%Y%m%dT%H%M%SZ; }
printf 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:test\r\nBEGIN:VEVENT\r\nUID:tea\r\nDTSTAMP:20270101T000000Z\r\nDTSTART:%s\r\nSUMMARY:Tea with Bob\r\nBEGIN:VALARM\r\nACTION:DISPLAY\r\nTRIGGER:-PT5M\r\nEND:VALARM\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n' \
    "$(stamp $(($(date +%s) + 305)))" > /tmp/tea.ics
agenda() { ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 /bin/omg-agenda "$@"; }
agenda import /tmp/tea.ics > /check/agenda 2>&1
until_said 'alert "Tea with Bob'
say "tea soon"
until_said 'alert "Tea with Bob.*\[focused\]'
say "to the tea"
while grep -q 'alert "Tea with Bob' $said; do sleep 0.2; done
# Then calendars and address books on a server on the computer outside
window=/tmp/said-calendar
ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 OMG_OUTLINE=/tmp/said /bin/omg-calendar &
until_window 'button "Tea with Bob"'
until_said 'button "Calendar".*\[pressed\]'
say calendar
until_window 'dialog "Accounts"'
say accounts
until_window 'dialog "Add an account"'
say "add account"
until_window 'dialog "Is this the right server?"'
say "which server"
until_window 'dialog "The account is there"'
say "account there"
until_window 'checkbox "Work" \[checked\]'
until ! grep -q 'dialog "The account is there"' $window; do sleep 0.2; done
say "calendars there"
until ! grep -q 'dialog "Accounts"' $window; do sleep 0.2; done
say "at the days"
until_window 'dialog "A new event"'
say "new event"
until_window 'button "lunch"'
say "written down"
while ps -e -o comm= | grep -q -x omg-calendar; do sleep 0.2; done
say "calendar closed"
window=/tmp/said-contacts
ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 OMG_OUTLINE=/tmp/said /bin/omg-contacts &
until_window 'button "New contact…"'
until_said 'button "Contacts".*\[pressed\]'
say contacts
until_window 'dialog "A new contact"'
say "new contact"
until_window 'option "bob"'
say "bob there"
while ps -e -o comm= | grep -q -x omg-contacts; do sleep 0.2; done
{ agenda today; agenda calendars; } > /check/dates 2>&1
grep -r -l analytical /home/ada >> /check/mail.plain 2> /dev/null
say "contacts closed"

# Pictures in memory that a program and the window server share, on a server of its own
# (tests/desktop/shared.omg)
printf '#!/bin/sh\nexec /check/shared > /tmp/shared.sh.said 2>&1\n' > /tmp/shared.sh
chmod 755 /tmp/shared.sh
ada /bin/env HOME=/home/ada XDG_RUNTIME_DIR=/run/user/1000 /bin/omg-desktop --script /check/shared.script > /check/shared.server 2>&1
cat /tmp/shared.sh.said > /check/shared.said
say "pictures shared"

# Who ends the window server gets the login screen, and until it is there the
# keyboard belongs to nobody: what is typed must not become a command of root's.
rm -f /tmp/said-desktop
timed status > /check/time 2>&1
date +%s > /check/now
say "end it"
until grep -q 'textbox "Password" \[focused\]' /tmp/said-desktop 2> /dev/null; do sleep 0.2; done
sleep 1
ls /typed > /check/typed 2>&1
# Look first: what waits for this file ends when it is there.
{ ps -e -o user=,args= | grep '^ada' | grep -v ' ps '; } > /check/left
touch /tmp/logged-out
until [ -s /home/ada/still ] && [ -s /home/ada/minutes ]; do sleep 0.2; done
say done
poweroff
