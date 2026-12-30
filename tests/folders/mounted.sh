#!/bin/bash
# tests/folders/mounted.sh BIN DIR: folders that are mounted, compared with an ordinary disk.
#
# tests/folders.sh starts this as root, which mounting needs. BIN has the programs (omg-folder,
# inmemory, calls, between, neighbours, window_test, sshd, sftp-server, ssh-keygen, and some of tools/unix), DIR is for files. Each line that
# this prints is a check: "ok ..." or "FAILED ...".

set -u
BIN=$1 D=$2
mkdir -p "$D"
PIDS=""
finish() {
    local line at
    while read -r line; do
        at=$(printf '%b' "$(echo "$line" | cut -d' ' -f2)")
        case "$at" in "$D"/*|/net/127.0.0.1-ft-*) umount -l "$at" ;; esac
    done < /proc/mounts
    kill $PIDS 2> /dev/null
    # helpers of Samba, which would stay for a while
    pkill -f -- "--configfile=$D/samba/" 2> /dev/null
    wait $PIDS 2> /dev/null
    rm -rf "$D"
    [ -n "$HAD_NET" ] || rmdir /net 2> /dev/null
}
HAD_NET=$([ -d /net ] && echo yes)
trap finish EXIT

is() { # WHAT WANTED SEEN
    if [ "$2" = "$3" ]; then echo "ok $1"; else echo "FAILED $1: $(printf '%s' "$3" | head -c 600 | tr '\n' '|') and not $(printf '%s' "$2" | head -c 300 | tr '\n' '|')"; fi
}
# until SECONDS COMMAND...: waits for something to be true.
until_() {
    local end=$((SECONDS + $1))
    shift
    until "$@"; do [ $SECONDS -lt $end ] || return 1; sleep 0.05; done
}
says() { grep -q "$1" "$2" 2> /dev/null; }
# What the calls SEED N do in the directory AT, and on an ordinary disk.
calls_in() { (cd "${1:?}" && shift && timeout -k 1 120 "$BIN/calls" "$@" 2>&1); }
ordinary() { local d; d=$(mktemp -d "$D/ordinary.XXXXXX"); calls_in "$d" "$@"; rm -rf "$d"; }
# same WHAT AT CALLS...: nothing differs. In a new directory below AT.
same() {
    local what=$1 at name
    # never anywhere else, if the folder is not there
    if [ -z "$2" ] || ! at=$(mktemp -d "$2/new.XXXXXX"); then
        echo "FAILED $what: there is no folder"
        return 1
    fi
    shift 2
    name="$D/said.$BASHPID"
    ordinary "$@" > "$name.1"
    calls_in "$at" "$@" > "$name.2"
    # The disk of OMG OS does not remember when a file was read.
    if [ "$(uname -s)" = OMG-OS ]; then sed -i 's/^\([0-9]* utimes .* at \)[0-9]* /\1/' "$name.1" "$name.2"; fi
    if [ -n "${KINDS:-}" ]; then for i in 1 2; do kinds < "$name.$i" > "$name.k"; mv "$name.k" "$name.$i"; done; fi
    is "$what" "" "$([ -s "$name.1" ] || echo "no calls at all"; diff "$name.1" "$name.2" | head -6)"
}
# Without the rights of files, which SMB does not have: only what kind they are.
kinds() { awk '{ for (i = 1; i < NF; i++) if ($i == "mode") { $(i) = "kind"; $(i + 1) = int($(i + 1) / 4096) } print }'; }

# cut_again WHAT AT: files go there and back while the connection is cut again and again. Only
# what may be done twice: when the answer to "make this, if it is not there" is lost with the
# connection, nobody can say whether it was made.
cut_again() {
    local i from="$D/tree" to="$2/all" bad=""
    if [ -z "$2" ]; then
        echo "FAILED $1: there is no folder"
        return 1
    fi
    if [ ! -d "$from" ]; then for i in $(seq 25); do mkdir -p "$from/$i"; head -c $((i * i * 1500)) /dev/urandom > "$from/$i/a"; echo "$i" > "$from/$i/b"; done; fi
    for i in $(seq 25); do
        { mkdir -p "$to/$i" && cat "$from/$i/a" > "$to/$i/a" && cat "$from/$i/b" > "$to/$i/b"; } || bad="$bad $i"
        sleep 0.1
    done
    is "$1: they get there" "" "$bad"
    is "and they are right" "" "$(diff -r "$from" "$to" 2>&1 | head -5)"
}

# --- in memory: the kernel and the tree -----------------------------------------------------------

mkdir -p "$D/m"
in_memory() { # ARGS...: a folder at $D/m
    # The one before has said "ready" there as well.
    rm -f "$D/memory.log"
    "$BIN/inmemory" "$D/m" "$@" > "$D/memory.log" 2>&1 &
    MEMORY=$!
    # Without it the calls would only compare two ordinary directories.
    until_ 10 says ready "$D/memory.log" || echo "FAILED it is mounted: $(tail -1 "$D/memory.log")"
}
no_memory() { umount "$D/m"; wait $MEMORY; }
in_memory 0
same "2000 random calls" "$D/m" 101 2000
is "a large file" "$(head -c 20000000 /dev/urandom | tee "$D/large" | md5sum)" "$(cp "$D/large" "$D/m/large"; md5sum < "$D/m/large")"
rm -f "$D/m/large"
for i in 1 2 3; do ( same "at the same time as two others, $i" "$D/m" $((i + 200)) 800 ) & done
wait $(jobs -p | grep -v "^$MEMORY$")
no_memory
is "nothing is left open" "over, 0 requests without an answer, 0 files open" "$(tail -1 "$D/memory.log" | cut -d, -f1-3)"
in_memory 3
same "answers that take 3 ms" "$D/m" 102 500
no_memory
in_memory -6
same "answers in any order" "$D/m" 103 500
no_memory
# Names of 100 Chinese characters, as Windows and Macs have them, are too long for a kernel.
in_memory long
is "a name with more than 255 bytes is cut, and says so" "~3ca5024b.text ~5f56ca41.txt" "$(cd "$D/m"/*/ && ls | tr -d 漢 | tr '\n' ' ' | sed 's/ $//')"
is "what is cut can be read, replaced, moved and removed" "one three two gone" "$(cd "$D/m"/*/ && { cat *.txt && echo three > new && mv new *.txt && cat *.txt &&
    mv *.text .. && cat ../*.text && rm ../*.text && ls ../*.text 2> /dev/null || echo gone; } | tr '\n' ' ' | sed 's/ $//')"
long=$(ls "$D/m"/*/*.txt)
no_memory
in_memory long
is "whoever knows it from an earlier time finds it" "one" "$(cat "$long")"
no_memory
in_memory 0 write 3 28
is "a disk that gets full says so" "No space left on device" "$(dd if=/dev/zero of="$D/m/x" bs=131072 count=20 2>&1 | grep -o "No space left on device" | head -1)"
no_memory
# Little is written at once, and whether there was room for it only closing the file tells.
mkdir -p "$D/little/f"
echo "some words" > "$D/little/a"
echo "more of them" > "$D/little/f/b"
while read -r left what; do
    in_memory 0 write 1 28
    said=$(cd "$D/little" && M="$D/m" PATH="$BIN:$PATH" bash -c "$what" 2>&1)
    ended=$([ $? = 0 ] || echo "it failed")
    there=$(ls -A "$D/m")
    is "closing finds the disk full: $what" "it failed, No space left on device, $left" \
        "$ended, $(echo "$said" | grep -o "No space left on device" | head -1), ${there:-nothing}"
    no_memory
done <<'END'
nothing mv a $M/a
nothing mv f $M/f
a cp a $M/a
a install a $M/a
t.tar tar cf $M/t.tar f
t.tgz tar czf $M/t.tgz f
nothing zip $M/t.zip a
a sort -o $M/a a
a tee $M/a < a
a cat a > $M/a
END
is "and what was to be moved is where it was" "some words more of them" "$(cat "$D/little/a" "$D/little/f/b" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
in_memory 0 list 2 5
ls "$D/m" > /dev/null 2>&1
is "a list that cannot be read is an error" "Input/output error" "$(sleep 1.5; ls "$D/m" 2>&1 > /dev/null | grep -o "Input/output error" | head -1)"
no_memory

# --- cameras and phones on USB, which do not exist (tests/usb) -------------------------------------

mkdir -p "$D/usb"
on_usb() { # KIND
    rm -f "$D/usb.log"
    "$BIN/usb-folder" "$D/usb" "$1" "$BIN/usb-stand_in" > "$D/usb.log" 2>&1 &
    USB=$!
    until_ 10 says ready "$D/usb.log" || echo "FAILED a $1 is mounted: $(tail -1 "$D/usb.log")"
}
no_usb() { umount "$D/usb"; wait $USB; is "nothing is left open there" "over, 0 requests without an answer, 0 files open" "$(tail -1 "$D/usb.log")"; }
# phone:plain only takes files as a whole
for kind in phone phone:plain phone:plain:apart:half:lively; do
    on_usb $kind
    at="$D/usb/Internal shared storage"
    same "1500 random calls on a $kind" "$at" 109 1500 simple
    for i in 1 2 3; do ( same "at the same time as two others, $i" "$at" $((i + 210)) 500 simple ) & done
    wait $(jobs -p | grep -v "^$USB$")
    is "20 MB there and back" "$(md5sum < "$D/large")" "$(cp -p "$D/large" "$at/large" 2>&1; mv "$at/large" "$at/Music/large" 2>&1; echo 3 > /proc/sys/vm/drop_caches; md5sum < "$at/Music/large")"
    is "a file that is too large for it is an error" "No space left on device" "$(cp "$D/large" "$D/usb/SD card/large" 2>&1 | grep -o "No space left on device" | head -1)"
    is "what is left of it can go" "" "$(rm "$D/usb/SD card/large" 2>&1; ls "$D/usb/SD card" | grep "large\|part")"
    no_usb
done
# It takes a file and says when it is closed that it did not get it.
on_usb phone:plain:spills
for size in 3000 20000000; do
    head -c $size "$D/large" > "$D/moved"
    is "the file manager keeps a file of $size bytes that did not arrive" "[\"the disk cannot be read or written here\", \"not all of it could be copied, so it is still here too\"] $size" \
        "$("$BIN/files_test" --move "$D/moved" "$at/moved" 2>&1) $(stat -c %s "$D/moved")"
done
is "and nothing of it stays there" "" "$(ls -A "$at" | grep "moved\|part")"
no_usb
on_usb camera
is "the pictures of a camera" "5" "$(find "$D/usb" -name '*.JPG' -type f -size +0 | wc -l)"
is "it takes no files" "Read-only file system" "$(cp "$D/large" "$(find "$D/usb" -name '*.JPG' -printf '%h' -quit)/x" 2>&1 | grep -o "Read-only file system")"
no_usb
on_usb phone:gone=60
is "one that is pulled out is an error for all who read there" "" "$(timeout 20 cat "$D/usb"/*/*/*/*.mp4 2> /dev/null | head -c 1000000000 > /dev/null; [ $? = 124 ] && echo "somebody still waits")"
until_ 5 says "^over" "$D/usb.log"
is "and the end" "over: it was unplugged" "$(tail -1 "$D/usb.log")"
wait $USB
umount -l "$D/usb"

# --- the command, over SSH ------------------------------------------------------------------------

export HOME="$D/home" USER=root
F="$BIN/omg-folder"
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
"$BIN/ssh-keygen" -q -t ed25519 -N '' -f "$HOME/.ssh/id_ed25519" < /dev/null
"$BIN/ssh-keygen" -q -t ed25519 -N '' -f "$D/host" < /dev/null
cp "$HOME/.ssh/id_ed25519.pub" "$D/allowed"
FILES=$(ls /usr/lib/openssh/sftp-server /usr/libexec/openssh/sftp-server 2> /dev/null | head -1)
printf '%s\n' "Port 0" "ListenAddress 127.0.0.1" "HostKey $D/host" "StrictModes no" "PermitRootLogin yes" \
    "AuthorizedKeysFile $D/allowed" "Subsystem sftp ${FILES:-$BIN/sftp-server}" > "$D/sshd.conf"
"$BIN/sshd" -f "$D/sshd.conf" > "$D/sshd.log" 2>&1 &
PIDS="$PIDS $!"
until_ 10 says "^waiting at" "$D/sshd.log"
SSH=$(sed -n 's/^waiting at .*://p' "$D/sshd.log")
printf 'StrictHostKeyChecking accept-new\nUserKnownHostsFile %s/known\n' "$D" > "$HOME/.ssh/config"

mkdir -p "$D/ft-ssh/inside"
echo hello > "$D/ft-ssh/inside/a"
A="sftp://127.0.0.1:$SSH$D/ft-ssh"
is "a folder of a computer with SSH" "/net/127.0.0.1-ft-ssh" "$("$F" open "$A" 2> /dev/null)"
is "it is there" "hello" "$(cat /net/127.0.0.1-ft-ssh/inside/a 2>&1)"
is "it is in the list" "/net/127.0.0.1-ft-ssh $A" "$("$F" list | grep ft-ssh | xargs)"
is "whoever opens it again gets the same" "/net/127.0.0.1-ft-ssh" "$("$F" open "$A" 2>&1)"
cp "$D/large" /net/127.0.0.1-ft-ssh/large
is "20 MB there" "$(md5sum < "$D/large")" "$(md5sum < "$D/ft-ssh/large")"
is "and back" "$(md5sum < "$D/large")" "$(echo 3 > /proc/sys/vm/drop_caches; md5sum < /net/127.0.0.1-ft-ssh/large)"
rm /net/127.0.0.1-ft-ssh/large
if [ -n "$FILES" ]; then
    same "1000 random calls over SSH" /net/127.0.0.1-ft-ssh 104 1000
fi
(cd /net/127.0.0.1-ft-ssh && "$F" close "$A" > "$D/out" 2>&1; echo $? >> "$D/out")
is "a folder that somebody is in is not closed" "1" "$(tail -1 "$D/out")"
is "and then it is" "0 " "$("$F" close "$A" 2>&1; echo "$?" "$("$F" list | grep ft-ssh)")"
is "nothing of it is left" "" "$(pgrep -af "$BIN/omg-folder" | head -3)"
is "a directory that is not there" "1" "$("$F" open "sftp://127.0.0.1:$SSH$D/ft-nothing" > /dev/null 2>&1; echo $?)"
is "a computer that is not there" "1" "$("$F" open "sftp://127.0.0.1:1/ft-x" > /dev/null 2>&1; echo $?)"

# between NAME PORT [MS]: BETWEEN is the port of somebody in between, whom $D/NAME.word tells what to do
between() {
    echo go > "$D/$1.word"
    "$BIN/between" "$2" "$D/$1.word" ${3:-} > "$D/$1.between" 2>&1 &
    PIDS="$PIDS $!"
    until_ 10 test -s "$D/$1.between"
    BETWEEN=$(head -1 "$D/$1.between")
}
# open_there ADDRESS: opens it, M is where. The line may be cut while it logs in, and that is an
# error for whoever waits, so more than once.
open_there() {
    local i
    for i in 1 2 3 4 5 6; do M=$("$F" open "$1" 2> /dev/null) && [ -n "$M" ] && return; done
}
CUT_MS=${CUT_MS:-900}                       # a slow machine needs longer to log in
mkdir -p "$D/ft-cut"
between cut "$SSH" $CUT_MS
open_there "sftp://127.0.0.1:$BETWEEN$D/ft-cut"
cut_again "a connection that is cut again and again" "$M"
"$F" close "$M" || "$F" close -f "$M"
echo end > "$D/cut.word"
until_ 10 says cuts "$D/cut.between"
is "it was cut" "yes" "$([ "$(sed -n 's/ cuts//p' "$D/cut.between")" -gt 2 ] && echo yes)"

# --- a server that says nothing any more ------------------------------------------------------------

mkdir -p "$D/ft-silent/inside"
between silent "$SSH"
M=$("$F" open "sftp://127.0.0.1:$BETWEEN$D/ft-silent" 2> /dev/null)
ls "$M" > /dev/null
sleep 2.5
echo stop > "$D/silent.word"
sleep 0.2
start=$SECONDS
is "a server that says nothing any more: an error" "1" "$(timeout 60 ls "$M/inside" > "$D/out" 2>&1; [ $? = 2 ] && echo 1)"
is "which does not take for ever" "yes" "$([ $((SECONDS - start)) -lt 40 ] && echo yes || echo $((SECONDS - start)))"
start=$SECONDS
for i in 1 2 3; do ls "$M/inside" > /dev/null 2>&1; done
is "and then at once" "yes" "$([ $((SECONDS - start)) -lt 8 ] && echo yes || echo $((SECONDS - start)))"
echo go > "$D/silent.word"
is "when it speaks again all is as before" "inside" "$(until_ 30 eval 'ls "$M" > "$D/out" 2>&1'; cat "$D/out")"
"$F" close "$M" || "$F" close -f "$M"
echo end > "$D/silent.word"

# --- computers that have folders ------------------------------------------------------------------------

mkfifo "$D/go-on"
cat > "$D/neighbours.sh" <<'END'
# in a network of its own: nobody else is asked
ip link set lo up multicast on || exit 1
for i in 1 2 3 4; do ip address add 10.9.9.$i/32 dev lo; done
ip route add 239.0.0.0/8 dev lo src 10.9.9.1 || exit 1
"$1/neighbours" 5300 < "$2/go-on" > "$2/neighbours.log" 2>&1 &
exec 3> "$2/go-on"
for i in $(seq 100); do grep -q ready "$2/neighbours.log" 2> /dev/null && break; sleep 0.1; done
OMG_NAMES_PORT=5300 "$1/omg-folder" find 2>&1 | sort
END
is "computers that say that they have folders for others" "Other smb://10.9.9.3
The NAS smb://nas.local
The\\010NAS sftp://nas.local:2200
WINPC smb://winpc.local" "$(unshare -n bash "$D/neighbours.sh" "$BIN" "$D" 2>&1 | sed 's/   */ /')"

# --- shared folders, where Samba is ---------------------------------------------------------------

if ! command -v smbd > /dev/null || ! command -v smbpasswd > /dev/null; then
    echo "skipped shared folders (no Samba here)"
    exit 0
fi
umask 022
S="$D/samba"
mkdir -p "$S"/{private,lock,state,cache,pid} "$D/ft-share"
# samba NAME SETTING...: a server of its own at port SMB
samba() {
    local name=$1 line
    shift
    SMB=$((20000 + RANDOM % 12000))
    mkdir -p "$S/$name"/{lock,state,cache,pid}
    {
        echo "[global]"
        printf ' %s\n' "smb ports = $SMB" "interfaces = 127.0.0.1" "bind interfaces only = yes" "private dir = $S/private" \
            "lock directory = $S/$name/lock" "state directory = $S/$name/state" "cache directory = $S/$name/cache" "pid directory = $S/$name/pid" \
            "ncalrpc dir = $S/$name/lock/ncalrpc" "passdb backend = tdbsam" "server min protocol = SMB2_02" "map to guest = Bad User" \
            "log file = $S/$name/log" "disable spoolss = yes" "load printers = no" "$@"
        printf ' %s\n' "[ft]" "path = $D" "read only = no" "force user = root" "[ft-guests]" "path = $D/ft-share" "read only = no" "guest ok = yes" "force user = root"
    } | sed 's/^ \[/[/' > "$S/$name.conf"
    # in a group of its own: at its end it ends everybody who is in its group
    setsid smbd -s "$S/$name.conf" -F --no-process-group > "$S/$name.out" 2>&1 &
    PIDS="$PIDS $!"
    until_ 20 eval "(exec 3<> /dev/tcp/127.0.0.1/$SMB) 2> /dev/null"
}
printf '#!/bin/sh\necho "%s"\n' 'a $trange password' | sed 's/\$/\\$/' > "$D/right.sh"
printf '#!/bin/sh\necho x >> %s/asked\necho wrong\n' "$D" > "$D/wrong.sh"
chmod +x "$D/right.sh" "$D/wrong.sh"
export SSH_ASKPASS="$D/right.sh" SSH_ASKPASS_REQUIRE=force
KINDS=yes

samba newest
printf '%s\n%s\n' "$("$D/right.sh")" "$("$D/right.sh")" | smbpasswd -c "$S/newest.conf" -s -a root > "$S/passwd.out" 2>&1
A="smb://root@127.0.0.1:$SMB/ft/ft-share"
is "a shared folder" "/net/127.0.0.1-ft-share" "$("$F" open "$A" 2>&1)"
same "1000 random calls on it" /net/127.0.0.1-ft-share 106 1000 x
cp "$D/large" /net/127.0.0.1-ft-share/large
is "20 MB there" "$(md5sum < "$D/large")" "$(md5sum < "$D/ft-share/large")"
is "and back" "$(md5sum < "$D/large")" "$(echo 3 > /proc/sys/vm/drop_caches; md5sum < /net/127.0.0.1-ft-share/large)"
is "no password where others see it" "" "$(grep -la 'trange passwor[d]' /proc/[0-9]*/cmdline /proc/[0-9]*/environ 2> /dev/null)"
is "nobody else can read what travels" "AES" "$(smbstatus -s "$S/newest.conf" -p 2> /dev/null | grep -o "AES-[0-9]*-GCM" | head -1 | cut -d- -f1)"
rm /net/127.0.0.1-ft-share/large
(
    # README and readme are one file there: a copy of one over the other would be the end of it
    mkdir /net/127.0.0.1-ft-share/names && cd /net/127.0.0.1-ft-share/names || exit
    echo text > a
    cp a A 2> /dev/null
    is "two spellings of a name are one file" "text yes" "$(cat a) $([ a -ef A ] && echo yes)"
    ls > /dev/null
    is "also when it is known what is there" "text" "$(cat A 2>&1)"
    is "a new spelling" "A" "$("$BIN/mv" a A 2>&1; ls)"
    mkdir X && "$BIN/mv" -T X x
    is "and one for a directory" "A x" "$(sleep 1.2; ls | xargs)"
)
is "it is closed" "0" "$("$F" close "$A" > /dev/null 2>&1; echo $?)"
is "a wrong password is asked for three times, and that is all" "1 3" "$(SSH_ASKPASS="$D/wrong.sh" "$F" open "$A" > "$D/out" 2>&1; echo "$? $(wc -l < "$D/asked")")"
is "a folder that is not shared" "1 127.0.0.1 has no folder ft-other" "$("$F" open "smb://root@127.0.0.1:$SMB/ft-other" > "$D/out" 2>&1; echo "$? $(grep -o "127.0.0.1 has no.*" "$D/out")")"
G="smb://guest@127.0.0.1:$SMB/ft-guests"
echo open > "$D/ft-share/for all"
is "which folders it has" "smb://root@127.0.0.1:$SMB/ft|smb://root@127.0.0.1:$SMB/ft-guests" "$("$F" shares "smb://root@127.0.0.1:$SMB" 2> /dev/null | sort | paste -sd '|')"
is "a guest may see them too" "2" "$("$F" shares "smb://guest@127.0.0.1:$SMB" 2> /dev/null | grep -c "^smb://guest@")"
while IFS= read -r line; do
    case "$line" in *FAILED*) echo "FAILED ${line/: FAILED/}" ;; *) echo "ok $line" ;; esac
done < <(SECRET="$("$D/right.sh")" timeout 100 "$BIN/window_test" "$D/window" "$F" "smb://127.0.0.1:$SMB" root 2>&1)
is "as a guest" "/net/127.0.0.1-ft-guests open" "$("$F" open "$G" 2>&1 | xargs) $(cat "/net/127.0.0.1-ft-guests/for all")"
"$F" close "$G"
rm "$D/ft-share/for all"
between smbcut "$SMB" $CUT_MS
open_there "smb://root@127.0.0.1:$BETWEEN/ft/ft-share"
cut_again "a shared folder over a connection that is cut again and again" "$M"
"$F" close "$M" || "$F" close -f "$M"
echo end > "$D/smbcut.word"
for way in "SMB2_02:server max protocol = SMB2_02" "SMB2_10:server max protocol = SMB2_10" "SMB3_00:server max protocol = SMB3_00" \
    "AES-256-GCM:server smb3 encryption algorithms = AES-256-GCM" "AES-128-CCM:server smb3 encryption algorithms = AES-128-CCM" "SMB3_11:server smb encrypt = off"; do
    samba "${way%%:*}" "${way#*:}"
    M=$("$F" open "smb://root@127.0.0.1:$SMB/ft/ft-share" 2> "$D/out")
    same "200 random calls with ${way#*:}" "$M" 108 200 x
    is "and it is that" "${way%%:*}" "$(smbstatus -s "$S/${way%%:*}.conf" -p 2> /dev/null | grep -o -- "${way%%:*}" | head -1)"
    "$F" close "$M" || "$F" close -f "$M"
done
is "no password in a file" "" "$(grep -rl 'trange password' "$D" 2> /dev/null | grep -v "right.sh")"
