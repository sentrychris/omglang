# tests/cron/service.sh: a service, and what it does while the clock is moved.
#
#   bash tests/cron/service.sh BIN DIR
#
# BIN has the built programs, everything else is in DIR. What it prints is
# compared with service.expected. The clock stands still until `at_time` moves
# it, and says how busy the machine is, so nothing here depends on the real one.

B=$1
D=$2
export TZ=UTC OMG_CRON=$D/run/cron/socket HOME=$D/home/ada PATH="$B:$PATH" EDITOR="$D/editor"
mkdir -p "$D/etc/cron.d" "$D/home/ada/.config/omg" "$D/home/linus" "$D/run" "$D/var/spool"
printf 'ada:x:%s:%s:Ada:/home/ada:/bin/sh\nlinus:x:64242:64242:Linus:/home/linus:/bin/sh\n' "$(id -u)" "$(id -g)" > "$D/etc/passwd"
printf 'ada:x:%s:\n' "$(id -g)" > "$D/etc/group"
cd "$D/home/ada" || exit 1
LOG=$D/var/log/cron/ada.log

at_time() {
    printf '%s\n%s\n' "$(($(date -d "$1" +%s) * 1000))" "${2:-0.1}" > "$D/clock.new"
    mv "$D/clock.new" "$D/clock"
    echo "-- it is $1"
}
# until <seconds> <command...>
until_true() {
    local i n=$(($1 * 50))
    shift
    for ((i = 0; i < n; i++)); do
        "$@" 2>/dev/null && return 0
        sleep 0.02
    done
    echo "this did not happen: $*"
}
has() { [ "$(grep -c -e "$2" "$1")" -ge "${3:-1}" ]; }
gone() { ! kill -0 "$1"; }
idle() { [ -z "$(atq -q =)" ]; }
# What is new in the log, once so many have ended. Those that run at the same
# time end in any order, so they are sorted.
seen=0
news() {
    until_true 20 ended "$1"
    fresh_lines | awk '/^[0-9]/ { if (b) print b; b = $0; next } { b = b "\001" $0 } END { if (b) print b }' |
        sort | tr '\001' '\n' | sed -E 's/ after [0-9]+\.[0-9] s:/ after a while:/; s|'"$D"'|DIR|g'
    seen=$(wc -l < "$LOG")
}
fresh_lines() { tail -n +$((seen + 1)) "$LOG"; }
ended() { [ "$(fresh_lines | grep -c '^[0-9]')" -ge "$1" ]; }
# Whatever is due has been begun when the service has looked twice more.
looked() { sleep 0.3; }
quiet() {
    looked
    [ "$(wc -l < "$LOG")" = "$seen" ] && echo "nothing new" || news 0
}
start() {
    crond --root "$D" --same-user --clock "$D/clock" >> "$D/crond.log" 2>&1 &
    CROND=$!
    until_true 10 atq
}
stop() {
    kill $CROND
    wait $CROND
    echo "the service has ended with $?"
}

section() { printf '\n=== %s ===\n' "$1"; }

at_time "2035-03-05 09:58:00"           # a Monday
start

section "a table"
crontab -l; echo "code $?"
cat > one <<'EOF'
# what Ada wants
GREETING="good day"
* * * * * echo "$GREETING"; pwd; echo to stderr >&2
30 9 * * mon-fri echo work
@daily echo daily
@reboot echo boot
EOF
crontab one; echo "code $?"
crontab -l | cmp - one && echo "it is the same"
crontab --next | grep -v GREETING | sed -E 's/^... 20[0-9]{2}-[0-9]{2}-[0-9]{2}/DATE/' | sort   # by the real clock
printf '* * * * * echo no end' | crontab - && crontab -l
printf '61 * * * * x\n\n* * * * *\n' | crontab -; echo "code $?"
printf '61 * * * * x\n' > bad; crontab -T bad; echo "code $?"
crontab -T one; echo "code $?"
crontab one two; echo "code $?"
crontab missing; echo "code $?"
echo n | crontab -ri; echo; crontab -l | tail -1
crontab -r; echo "code $?"
crontab -r; echo "code $?"
crontab -u linus one; crontab -u linus -l | head -1; crontab -u linus -r
crontab -u nobody-there -l; echo "code $?"

section "changing it with an editor"
crontab one
printf '#!/bin/sh\n[ -f "$1" ] && echo "the editor has it"\n' > "$EDITOR"; chmod +x "$EDITOR"
crontab -e; echo "code $?"
printf '#!/bin/sh\necho "@daily echo more" >> "$1"\n' > "$EDITOR"
crontab -e; crontab -l | tail -2
printf '#!/bin/sh\necho "99 bad" >> "$1"\n' > "$EDITOR"
echo n | crontab -e 2>&1 | sed 's|/tmp/crontab-.*|FILE|'; crontab -l | tail -1
printf '#!/bin/sh\ngrep -q 99 "$1" && { echo "@weekly echo week" > "$1"; exit; }\necho "99 bad" >> "$1"\n' > "$EDITOR"
echo y | crontab -e; echo; crontab -l
printf '#!/bin/sh\nexit 3\n' > "$EDITOR"
crontab -e 2>&1 | sed "s|$D|DIR|"
VISUAL="sh -c 'echo \"with words: \$0\" | cut -c1-17'" crontab -e
crontab -r

section "what a table does"
crontab one
at_time "2035-03-05 09:58:59"; looked; [ -e "$LOG" ] || echo "nothing yet"
at_time "2035-03-05 09:59:00"; news 1
at_time "2035-03-05 09:59:30"; quiet
at_time "2035-03-05 10:01:10"; news 1
stat -c 'the log: %a' "$LOG"
cat > two <<'EOF'
0 12 * * * cat -n%first%second \% third
0 12 * * * exit 7
0 12 * * * yes 2> /dev/null | head -c 100000
0 12 * * * printf 'no end'
0 12 * * * TZ= HOME= env | grep -c OMG_; echo $USER $LOGNAME $SHELL
0 12 * * * umask; readlink /proc/self/fd/0
EOF
crontab two
at_time "2035-03-05 12:00:00"
until_true 20 has "$LOG" " after " 8
fresh_lines | sed -E 's/ after [0-9]+\.[0-9] s:/ after a while:/' | uniq -c | sort -k4 | sed 's/^ *//'
seen=$(wc -l < "$LOG")

section "the clock is changed"
printf '30 13 * * * echo half past one\n*/10 * * * * echo ten\n' | crontab -
at_time "2035-03-05 13:20:20"; news 1
at_time "2035-03-05 15:35:05"; news 1          # two hours late: that comes, the other one does not
at_time "2035-03-05 13:20:00"; quiet                     # and back again
at_time "2035-03-05 13:30:00"; news 1                # not a second time at half past one
at_time "2035-03-06 20:05:00"; quiet                     # more than three hours late: it does not come
at_time "2035-03-05 13:29:00"; quiet                     # a whole day back
at_time "2035-03-05 13:30:30"; news 2
printf '@daily echo daily\n' | crontab -
at_time "2035-03-08 07:00:00"; news 1              # three days, and once
quiet

section "switched off and on again"
crontab one; stop
cat "$D/var/spool/cron/done/ada"; echo
at_time "2035-03-10 08:00:00"; start
quiet                                                    # no @reboot: the machine is the same
at_time "2035-03-10 08:02:30"; news 2
stop; rm "$D/run/cron/started"; start
news 1
crontab -r

section "tables of the system"
printf 'SHELL=/bin/sh\n0 9 * * * linus echo system\n0 9 * * * nobody-there echo never\n0 9 * *\n' > "$D/etc/crontab"
printf '0 9 * * * ada echo from cron.d\n' > "$D/etc/cron.d/some"
at_time "2035-03-10 08:59:00"; looked; at_time "2035-03-10 09:00:00"; news 1
until_true 10 has "$D/var/log/cron/linus.log" system
sed -E 's/ after [0-9]+\.[0-9] s:/ after a while:/' "$D/var/log/cron/linus.log"
rm "$D/etc/crontab" "$D/etc/cron.d/some"

section "the zone of the user"
mkfifo "$D/pipe"
ln -s "$D/pipe" "$D/home/ada/.config/omg/desktop.toml"   # it must not wait for that
printf '0 9 * * * echo nine\n' | crontab -
rm "$D/home/ada/.config/omg/desktop.toml"
echo 'zone = "Asia/Tokyo"' > "$D/home/ada/.config/omg/desktop.toml"
printf '0 9 * * * echo nine\n' | crontab -
crontab --next | sed -E 's/^... 20[0-9]{2}-[0-9]{2}-[0-9]{2}/DATE/'
at_time "2035-03-11 00:00:00"; news 1
rm "$D/home/ada/.config/omg/desktop.toml"; crontab -r

section "at"
mkdir -p "$D/work"; cd "$D/work" || exit 1
echo 'pwd; umask; echo "$WORD"; cat' | (umask 027; WORD="it's a word" at -t 203503110010)
echo 'echo two' > two; at -f two -q z -t 203503110010.30
echo 'echo capital' | at -q C -t 203503110011
echo 'echo never' | at -t 203503120000
atq | sort; echo; at -l -q z; at -l 1 3; atq -q zz; echo "code $?"
at -c 1 | grep -v "^[A-Z_]*=" | sed "s|$D|DIR|"; at -c 1 | grep WORD
atrm 4 99; echo "code $?"; atq | sort
at -r; at -d x; echo "code $?"
# not from a pipe: at does not read what it refuses, and echo could complain
echo true > job
at 25:00 < job; echo "code $?"
at -t 200001010000 < job; echo "code $?"
at -t 20350311 < job; at < job; at -q 1 now < job; at -m now < job 2>&1 | sed 's/at .*:.*/at NOW/'
rm job
news 1
at_time "2035-03-11 00:09:59"; quiet; atq | wc -l
at_time "2035-03-11 00:10:00"; news 1
at_time "2035-03-11 00:10:30"; news 1
at_time "2035-03-11 00:11:00"; news 1
mkdir gone; (cd gone || exit; echo pwd | at -t 203503110015); rmdir gone
at_time "2035-03-11 00:15:00"; news 1
stop; echo 'echo after a restart' > two; start
at -f two -t 203503110030; stop; start; atq; at_time "2035-03-11 09:00:00"; news 1

section "batch"
for n in 1 2 3 4; do echo "echo batch $n" | batch 2>/dev/null; done
news 1; quiet; echo "$(atq | wc -l) still wait"
at_time "2035-03-11 09:00:59"; quiet
at_time "2035-03-11 09:01:00"; news 1; quiet
at_time "2035-03-11 09:02:00" 9999.5; quiet              # it has a lot to do
at_time "2035-03-11 09:02:10"; news 1
at_time "2035-03-11 09:03:00"; quiet; echo "$(atq | wc -l) still waits"
at_time "2035-03-11 09:03:10"; news 1; atq
batch now; echo "code $?"

section "while it runs"
echo "exec 2> /dev/null; trap 'echo told to end; exit 5' TERM; echo begun > $D/begun; while :; do sleep 0.05; done" | at -t 203503110905
at_time "2035-03-11 09:05:00"; until_true 10 [ -e "$D/begun" ]; atq
knock "$OMG_CRON" | sed "s|$D|DIR|g"
stop; news 1; [ -e "$OMG_CRON" ] || echo "no socket any more"
atq; echo "code $?"
