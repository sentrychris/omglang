#!/bin/bash
# SSH inside OMG OS (tools/ssh): a machine in QEMU that runs sshd, and this computer, which
# logs in to it, copies files and forwards ports; then the machine logs in to this
# computer. What needs no users of its own is in tests/ssh.sh.
#
# Skipped where qemu-system-x86_64 is not installed, unless OMG_OS_REQUIRE_QEMU=1 (which
# CI sets), when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "OMG-OS: SSH"

W="$TMPDIR_TEST/os-ssh"
QEMU="${QEMU:-qemu-system-x86_64}"
WAIT="${OMG_OS_BOOT_TIMEOUT:-60}"
mkdir -p "$W/bin" "$W/etc"

if ! command -v "$QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $QEMU was not found"
    else
        echo "  (skipped: qemu-system-x86_64 is not installed)"
    fi
    end_suite
fi

# os_wait <pattern>: wait until the machine's log has a line that matches.
os_wait() {
    local i
    for ((i = 0; i < WAIT * 10; i++)); do
        grep -q -- "$1" "$W/log" 2> /dev/null && return 0
        sleep 0.1
    done
    return 1
}
# os_type <words>: only small letters, blanks, - and &.
os_type() {
    local i ch
    for ((i = 0; i < ${#1}; i++)); do
        ch="${1:$i:1}"
        case "$ch" in ' ') ch=spc ;; '-') ch=minus ;; '&') ch=shift-7 ;; '=') ch=equal ;; esac
        echo "sendkey $ch 20" >&8 2> /dev/null
        sleep 0.04
    done
    echo "sendkey ret 20" >&8 2> /dev/null
}

# --- the disk ---

built=""
for part in shell/shell unix/cat unix/id unix/md5sum unix/ls unix/free unix/sleep ssh/ssh ssh/scp ssh/sshd ssh/sftp-server ssh/ssh-keygen; do
    built="$built$("$OMG_NATIVE" --build "tools/$part.omg" "$W/bin/$(basename "$part")" 2>&1 | grep -v '^built')"
done
"$OMG_NATIVE" --build tests/ssh/helper.omg "$W/helper" > /dev/null
assert_eq "the programs build" "" "$built"
"$W/bin/ssh-keygen" -q -t ed25519 -N '' -C one -f "$W/one" < /dev/null
# "words 1", as the login service of OMG OS keeps it
printf '%s\n' 'root:!:20000:0:99999:7:::' \
    'ada:$6$abcdefgh$qUkBWkXAhvAMiFv4hJOzyH/3WS1LRb7yZtI.kwVF8ySbI0FbTAZLFOCHKZ1QlXk6qSg/a3fhWzBbWOD7Y/f9L0:20000:0:99999:7:::' 'eve::20000:0:99999:7:::' > "$W/etc/shadow"
printf '%s\n' 'root:x:0:0:root:/root:/bin/sh' 'ada:x:1000:1000:Ada:/tmp:/bin/sh' 'eve:x:1001:1001:Eve:/tmp:/bin/sh' > "$W/etc/passwd"
printf '%s\n' 'root:x:0:' 'ada:x:1000:' 'audio:x:29:ada' 'eve:x:1001:' > "$W/etc/group"
head -c 1000000 /dev/urandom > "$W/data"
add=(--add "$W/etc/passwd=etc/passwd" --add "$W/etc/group=etc/group" --add "$W/etc/shadow=etc/shadow" --add "$W/one.pub=root/.ssh/authorized_keys"
    --add "$W/one=root/key" --add "$W/data=root/data" --add "$W/bin/shell=bin/sh")
for part in cat id md5sum ls free sleep ssh scp sshd sftp-server; do add+=(--add "$W/bin/$part=bin/$part"); done
cp -r tools/os/kernel "$W/kernel"
built=$("$OMG_NATIVE" --build tools/os/build_os.omg "$W/build_os" 2>&1 && "$W/build_os" --size 48 "${add[@]}" "$W/disk" 2>&1)
assert_contains "the disk too" "OMG-OS Image Build Complete" "$built"

# --- the machine ---

trap '' PIPE
mkfifo "$W/mon"
for try in 1 2 3 4 5; do
    PORT=$((20000 + RANDOM % 20000))
    : > "$W/log"
    "$QEMU" -m 256M -smp 2 -display none -snapshot -drive "format=raw,file=$W/disk.img" -serial "file:$W/log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22" -device virtio-net-pci,netdev=n0 < "$W/mon" > "$W/qemu.out" 2>&1 &
    MACHINE=$!
    exec 8> "$W/mon"
    sleep 0.5
    kill -0 $MACHINE 2> /dev/null && break
done
os_wait '^\[OMG-OS\] Console ready' && os_wait '^\[NET\] address 10.0.2.15'
# Four wrong passwords in a row, and this computer would not be heard for a while.
os_type "sshd -o persourcepenalties=no &"
os_wait '^\[TERM\] waiting at '
assert_eq "sshd starts, and makes the key of this computer" "0 1" "$? $(grep -c 'this computer has a new key: SHA256:' "$W/log")"

O="-F none -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$W/known"
S="within 60 $W/bin/ssh $O -o BatchMode=yes -p $PORT -i $W/one"
assert_eq "root gets in with a key" "uid=0(root) gid=0(root) groups=0(root)
3" "$($S root@127.0.0.1 'id; exit 3' < /dev/null 2> "$W/err"; echo $?)"
printf '#!/bin/sh\necho "$ANSWER"\n' > "$W/answer"
chmod +x "$W/answer"
os_password() {
    ANSWER="$1" SSH_ASKPASS="$W/answer" SSH_ASKPASS_REQUIRE=force within 60 "$W/bin/ssh" $O -o NumberOfPasswordPrompts=1 -p "$PORT" "$2@127.0.0.1" "$3" < /dev/null 2> /dev/null
    echo "[$?]"
}
assert_eq "ada with a password, and has ada's rights" "uid=1000(ada) gid=1000(ada) groups=1000(ada),29(audio)
[0]" "$(os_password 'words 1' ada id)"
assert_eq "another password does not fit" "[255]" "$(os_password 'words 2' ada id)"
assert_eq "who has no password is not let in without one" "[255] [255]" "$(os_password '' eve id) $(os_password 'x' eve id)"
assert_eq "root gets in with a key only" "[255]" "$(os_password 'words 1' root id)"
assert_eq "a user cannot become another" "[1]" "$(os_password 'words 1' ada 'cat > /root/x' | tail -1 | tr 2-9 1)"

SUM=$(md5sum < "$W/data")
assert_eq "files from there and to there" "$SUM $SUM" "$($S root@127.0.0.1 'cat data' < /dev/null | md5sum) $($S root@127.0.0.1 md5sum < "$W/data")"
mkdir "$W/tree"
cp "$W/data" "$W/tree/data"
echo eins > "$W/tree/zwei worte"
C="within 60 $W/bin/scp -q -r $O -o BatchMode=yes -P $PORT -i $W/one"
$C "$W/tree" root@127.0.0.1:/root/tree
$C root@127.0.0.1:/root/tree "$W/back"
assert_eq "a directory, with scp" "" "$(diff -r "$W/tree" "$W/back" 2>&1)"
assert_eq "a terminal, and Ctrl-C ends what runs there" "ready
^Cssh: over there the command was ended by the signal INT
[255]" "$(within 60 "$W/helper" terminal -e ready '^C' -- "$W/bin/ssh" $O -p "$PORT" -i "$W/one" -t root@127.0.0.1 'echo ready; sleep 20' 2>&1)"

# The machine calls a sshd on this computer, and itself.
cat "$W/one.pub" > "$W/allowed"
"$W/bin/ssh-keygen" -q -t ed25519 -N '' -C here -f "$W/host" < /dev/null
"$W/bin/sshd" -p 0 -h "$W/host" -f /dev/null -o "ListenAddress 127.0.0.1" -o "AuthorizedKeysFile $W/allowed" -o "StrictModes no" > "$W/here.log" 2>&1 &
HERE=$!
for ((i = 0; i < 100; i++)); do grep -q '^waiting' "$W/here.log" && break; sleep 0.1; done
AT=$(sed -n 's/^waiting at .*://p' "$W/here.log")
ME=$(id -un)
case "$(getent passwd "$ME" | cut -d: -f7)" in
    */false|*/nologin) echo "  - $ME cannot log in here: the way back is skipped" ;;
    *)
        assert_eq "from there to here" "in ${SUM%% *} -
0" "$($S root@127.0.0.1 "umask 077; cat key > k; ssh -i k -o StrictHostKeyChecking=accept-new -p $AT $ME@10.0.2.2 'echo in \$(md5sum)' < data" 2> "$W/err"; echo $?)"
        ;;
esac
"$W/bin/ssh" $O -o BatchMode=yes -p "$PORT" -i "$W/one" -N -L "$((PORT ^ 1)):127.0.0.1:22" -L "$((PORT ^ 2)):10.0.2.2:$AT" root@127.0.0.1 < /dev/null 2> /dev/null &
FORWARD=$!
sleep 2
os_by() { within 60 "$W/bin/ssh" -F none -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$W/known-$1" -p "$1" -i "$W/one" "$2@127.0.0.1" "echo by $3" < /dev/null 2> /dev/null; }
assert_eq "a port here leads to the machine" "by itself" "$(os_by $((PORT ^ 1)) root itself)"
kill $FORWARD $HERE

# What was given out comes back.
os_free() { $S root@127.0.0.1 free < /dev/null 2> /dev/null | awk '/^Mem/ { print $4 }'; }
os_twenty() {
    local i
    for ((i = 0; i < 20; i++)); do
        $S root@127.0.0.1 true < /dev/null 2> /dev/null &
        [ $((i % 4)) = 3 ] && sleep 1
    done
    wait $(jobs -p | grep -v "^$MACHINE$")
}
os_twenty
before=$(os_free)
os_twenty
after=$(os_free)
assert_eq "after twenty more logins the memory is what it was" "true" "$([ $((before - after)) -lt 200 ] && echo true || echo "$before KB free, then $after")"
$S root@127.0.0.1 "ls -l /etc/ssh" < /dev/null > "$W/keys" 2>&1
assert_contains "only root can read the computer's key" "-rw------- 1 root root" "$(cat "$W/keys")"
assert_eq "and nothing panicked" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$W/log")"
echo quit >&8 2> /dev/null
exec 8>&-
wait $MACHINE 2> /dev/null
trap - PIPE
