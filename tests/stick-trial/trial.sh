#!/bin/bash
# A trial of the installer image, in QEMU, the way its owner uses it on a laptop:
#
#   trial.sh OLD.img NEW.img plain|locked
#
# 1. The old image is a USB stick. It is installed on an NVMe disk of 477 GiB, with UEFI.
# 2. That disk starts alone. Ada is its first user, joins a wireless network and has files.
# 3. The new image is the stick. "Repair the system on it…" brings the installed one up to date.
# 4. The disk starts alone again: is everything as it was, and is it the new version?
#    Then back to the old version, in case the new one does not work there, and forward again.
# 5. The new image is installed on a second disk, on which there is a Linux. That starts alone.
#
# `locked`: both installs are encrypted. In the root of the source of NEW, on Linux.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$PWD/tests/lib.sh"
START=$(date +%s)
OLD="$1" NEW="$2" KIND="$3"
W="${TRIAL_DIR:-/tmp/trial-$KIND}"
mkdir -p "$W/logs"
SIZE=512110190592
TIMEOUT="${TRIAL_TIMEOUT:-600}"
CODE=/usr/share/OVMF/OVMF_CODE_4M.fd VARS=/usr/share/OVMF/OVMF_VARS_4M.fd
WORD="engine"; DISKWORD="lovely engine"
trap '' PIPE

tool() { "$OMG_NATIVE" --build "$1" "$W/$2" > /dev/null || exit 1; }
tool tools/os/image.omg image
tool tests/fixtures/os/locked.omg locked
tool tests/stick-trial/putinto.omg putinto
tool tests/os-system/as.omg as
tool tests/fixtures/os/usb_wifi.omg usb_wifi
tool tests/wifi/point.omg point
secret() { [ "$KIND" != locked ] || echo "$DISKWORD"; }

# The script inside, which is no part of the system: `tell` puts it on a stick, and `put` on
# the disk that OMG OS was installed on. Both are told what is to be done there.
INSIDE=("$HERE/inside.sh" check/inside.sh "$W/phase" check/phase "$W/as" check/as
    "$HERE/inside.toml" etc/services/trial.toml "$HERE/desktop.toml" etc/services/desktop.toml)
tell() {
    local i
    echo "$2" > "$W/phase"
    for ((i = 0; i < ${#INSIDE[@]}; i += 2)); do
        "$W/image" put "$1" "${INSIDE[i]}" "${INSIDE[i + 1]}" > /dev/null || { fail "the script gets onto $1"; finish_tests; }
    done
}
put() {
    echo "$2" > "$W/phase"
    "$W/putinto" "$1" "$(secret)" "${INSIDE[@]}" > /dev/null || { fail "the script gets onto $1"; finish_tests; }
}

# start <name> <options of QEMU...>
start() {
    NAME="$1"
    LOG="$W/logs/$1.log"
    shift
    : > "$LOG"
    rm -f "$W/monitor"; mkfifo "$W/monitor"
    "${QEMU:-qemu-system-x86_64}" -M q35 -cpu max -smp 2 -m 1G -display none -vga std -global VGA.xres=1024 -global VGA.yres=768 -nic none \
        -drive "if=pflash,format=raw,readonly=on,file=$CODE" -drive "if=pflash,format=raw,file=$W/vars.fd" \
        -device qemu-xhci,id=usb -device usb-kbd "$@" \
        -serial "file:$LOG" -monitor stdio < "$W/monitor" > "$W/logs/$NAME-qemu.out" 2>&1 &
    PID=$!
    exec 9> "$W/monitor"
}
disk() { echo -drive "if=none,id=disk,format=raw,file=$1,discard=unmap,detect-zeroes=unmap" -device nvme,serial=laptop,drive=disk; }
stick() { echo -drive "if=none,id=stick,format=raw,file=$1" -device usb-storage,drive=stick,bus=usb.0,removable=on,bootindex=0; }
alive() { kill -0 "$PID" 2> /dev/null; }
quit() {
    alive && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$PID" 2> /dev/null
    kernel_mistakes "$LOG"
}
stop_here() {
    fail "$1" "$(tail -n 60 "$LOG" | tr -d '\r')"
    echo "screendump $W/logs/$NAME.ppm" 2> /dev/null >&9; sleep 2
    quit
    finish_tests
}
off() {
    local i
    for ((i = 0; i < 1200; i++)); do alive || { exec 9>&-; wait "$PID"; kernel_mistakes "$LOG"; pass "$1"; return; }; sleep 0.1; done
    stop_here "$1"
}

key() { local k; for k in "$@"; do echo "sendkey $k 20" 2> /dev/null >&9; sleep 0.25; done; }
write() { local i c; for ((i = 0; i < ${#1}; i++)); do c="${1:$i:1}"; [ "$c" != " " ] || c=spc; key "$c"; done; }

# look <window>: what it says now, as far as the log has it whole
look() {
    tr -d '\r' < "$LOG" | awk -v n="$1" 'index($0, "look-begin " n) { b = ""; on = 1; next } index($0, "look-end " n) { last = b; next }
        on && (at = index($0, "look " n ": ")) { b = b substr($0, at + length(n) + 7) "\n" } END { printf "%s", last }'
}
# sees <window> <pattern> <what> [seconds]
sees() {
    local i
    for ((i = 0; i < ${4:-$TIMEOUT} * 2; i++)); do
        look "$1" | grep -qE -e "$2" && { [ -z "${3:-}" ] || pass "$3"; return 0; }
        alive || break
        sleep 0.5
    done
    stop_here "${3:-the window \"$1\" shows $2}"
}
# hears <word> <what>
hears() {
    local i
    for ((i = 0; i < TIMEOUT * 2; i++)); do
        grep -q -- "$1" "$LOG" && { pass "$2"; return 0; }
        alive || break
        sleep 0.5
    done
    stop_here "$2"
}
said() { tr -d '\r' < "$LOG" | sed -n "s/^.*test: $1//p"; }
# to <window> <pattern>: Tab until that has the keys
to() {
    local i
    for ((i = 0; i < 40; i++)); do
        look "$1" | grep -E '\[focused\]' | grep -qE -e "$2" && return 0
        key tab
        sleep 1.5
    done
    stop_here "Tab gets to $2"
}

unlock() {
    [ "$KIND" = locked ] || return 0
    hears 'unlock: asking for the password' "$NAME: the computer asks for the password of the disk"
    sleep 3
    write "$DISKWORD"; key ret
}
first_user() {
    sees desktop 'textbox "Your name".*\[focused\]' "$NAME: it starts, and asks who uses it"
    key a d a tab tab; write "$WORD"; key tab; write "$WORD"; key ret
    sees ada 'button "Programs"' "$NAME: Ada has a desktop"
}
installer() {
    key meta_l
    sees ada 'textbox "Search".*\[focused\]'
    write "install omg"
    sleep 3
    key ret
    sees installer 'textbox "Your password".*\[focused\]' "$NAME: the installer asks for her password"
    write "$WORD"; key ret
    sees installer 'nvme0n1, ' "$NAME: it shows the disk"
    local i
    for ((i = 0; i < 6; i++)); do
        look installer | grep -q '"On nvme0n1:' && break
        key down
        sleep 1.5
    done
    sees installer '"On nvme0n1:' "$NAME: she chooses it"
    look installer | sed 's/^/      /'
}
switch_off() {
    to installer 'button "Switch off"'
    key spc
    off "$NAME: the computer switches itself off"
}
install() {
    to installer 'button "Go on"'
    key spc
    sees installer 'textbox "Name of the computer".*\[focused\]'
    key ctrl-a; write attic; key tab; write berlin; key ret
    to installer 'button "Go on"'
    key spc
    sees installer 'checkbox "Encrypt the files".*\[focused\]'
    if [ "$KIND" = locked ]; then
        key spc
        to installer 'textbox "Password"'
        write "$DISKWORD"; key tab; write "$DISKWORD"
    fi
    to installer 'button "Go on"'
    key spc
    sees installer 'type: erase nvme0n1.*\[focused\]' "$NAME: the last question"
    look installer | sed 's/^/      /'
    write "erase nvme0n1"
    to installer 'button "Erase and install"'
    key spc
    sees installer '"OMG OS is installed"' "$NAME: OMG OS is installed" 3600
    switch_off
}
check_disk() {
    if [ "$KIND" = locked ]; then assert_eq "$2" "0 problems" "$("$W/locked" check "$1" "$DISKWORD" 2>&1)"
    else assert_contains "$2" ", 0 problems" "$("$W/image" check "$1" 2>&1)"; fi
}

# The air: an adapter that a program imitates, and an access point.
air() {
    "$W/usb_wifi" "$W/adapter.sock" "$1" quiet > "$W/logs/$NAME-adapter" 2>&1 & AIR=$!
    rm -f "$W/point.do"; mkfifo "$W/point.do"
    "$W/point" "$1" Home wpa2/wpa3 "a good password" 6 < "$W/point.do" > "$W/logs/$NAME-point" 2>&1 & POINT=$!
    exec 8> "$W/point.do"
}
no_air() { exec 8>&-; kill "$AIR" "$POINT" 2> /dev/null; wait "$AIR" "$POINT" 2> /dev/null; }
RADIO=(-chardev "socket,id=adapter,server=on,wait=off,path=$W/adapter.sock" -device usb-redir,chardev=adapter,bus=usb.0)
in_the_air() {
    local i
    rm -f "$W/adapter.sock"
    start "$@" "${RADIO[@]}"
    for ((i = 0; i < 100; i++)); do [ -S "$W/adapter.sock" ] && break; sleep 0.1; done
    air $((12000 + RANDOM % 7000))
}

section "$KIND: the old version, installed from a stick"
cp "$VARS" "$W/vars.fd"
cp --sparse=always "$OLD" "$W/old.img"; tell "$W/old.img" stick
cp --sparse=always "$NEW" "$W/new.img"; tell "$W/new.img" stick
truncate -s $SIZE "$W/disk.img"
start 1-install-old $(stick "$W/old.img") $(disk "$W/disk.img")
first_user; installer; install
check_disk "$W/disk.img" "nothing is wrong with the files on the disk"

section "$KIND: a computer that is used"
put "$W/disk.img" use
in_the_air 2-use $(disk "$W/disk.img")
unlock; first_user
hears 'test: joined' "it joins a wireless network"
hears 'test: files exit 0' "she has files"
hears 'test: kept' "what is on it is written down"
hears 'test: all done' "done"
off "it switches itself off"; no_air
BEFORE=$(said 'build ')
echo "      build $BEFORE; $(said kept) lines about its files; $(said 'name ')"
check_disk "$W/disk.img" "nothing is wrong with its files"

section "$KIND: brought up to date from the new stick"
start 3-repair $(stick "$W/new.img") $(disk "$W/disk.img")
first_user; installer
assert_contains "the window says that this keeps all files" "keeps all files and settings" "$(look installer)"
to installer 'button "Repair the system on it'
key spc
sees installer 'button "Repair"' "it says once more what happens"
look installer | sed 's/^/      /'
if [ "$KIND" = locked ]; then to installer 'textbox "Password of the disk"'; write "$DISKWORD"; fi
to installer 'button "Repair"'
key spc
sees installer '"OMG OS is repaired"' "the new version is on the disk" 3600
look installer | sed 's/^/      /'
switch_off
check_disk "$W/disk.img" "nothing is wrong with the files on the disk"

put "$W/disk.img" after
in_the_air 4-after $(disk "$W/disk.img")
unlock
sees desktop 'textbox "Password".*\[focused\]' "it starts, and knows Ada"
write "$WORD"; key ret
hears 'test: desktop' "her password is the same"
hears 'test: joined again' "it joins the wireless network by itself"
hears 'test: all done' "done"
off "it switches itself off"; no_air
said '' | grep -v '^look' | sed 's/^/      /'
assert_eq "her letter is there" "Dear Bob" "$(said 'letter: ')"
assert_eq "her planned task is there" "0 5 1 1 * echo early" "$(said 'crontab: ' | tail -n 1)"
assert_eq "her large files are whole" 1 "$(said 'film whole' | wc -l)"
assert_eq "its name, its place and its users are the same" "attic, zone Europe/Berlin, who ada" "$(said 'name ')"
assert_eq "nothing of what was there is gone or different, but for three lists" "" \
    "$(said 'differs <' | grep -vE '  /(etc/passwd|etc/group|var/lib/wifi/networks.json)$')"
assert_eq "no user and no group is gone from two of them" "" "$(said 'inside passwd <'; said 'inside group <')"
for word in Home "a good password"; do assert_contains "the third still has \"$word\"" "$word" "$(said 'inside networks.json >' | grep . || echo "$word, as nothing has changed")"; done
AFTER=$(said 'build ')
NEWEST=$("$W/image" get "$NEW" usr/lib/os-release "$W/release" > /dev/null; sed -n 's/^BUILD_ID=//p' "$W/release")
assert_eq "and it is the new version" "$NEWEST" "$AFTER"
[ "$BEFORE" != "$AFTER" ] && pass "which is another one than before" || fail "which is another one than before" "$BEFORE"
check_disk "$W/disk.img" "nothing is wrong with the files on the disk"

section "$KIND: back to the version before, and forward again"
for turn in "5-back $BEFORE" "6-forward $NEWEST"; do
    put "$W/disk.img" other
    in_the_air "${turn% *}" $(disk "$W/disk.img")
    unlock
    sees desktop 'textbox "Password".*\[focused\]' "$NAME: it starts, and knows Ada"
    write "$WORD"; key ret
    hears 'test: joined again' "$NAME: she logs in, and it joins the wireless network by itself"
    hears 'test: all done' "$NAME: done"
    off "$NAME: it switches itself off"; no_air
    said 'back: ' | sed 's/^/      /'
    assert_eq "$NAME: it is the version that it should be" "${turn#* }" "$(said 'build ')"
    assert_eq "$NAME: her letter is there" "Dear Bob" "$(said 'letter: ')"
    check_disk "$W/disk.img" "$NAME: nothing is wrong with the files on the disk"
done
rm -f "$W/disk.img"

section "$KIND: the new version, installed over a Linux"
# The first stick has a user by now.
cp --sparse=always "$NEW" "$W/new.img"; tell "$W/new.img" stick
truncate -s $SIZE "$W/linux.img"
printf '%s\n' 'label: gpt' 'size=1048576,type=U' 'type=L' | sfdisk -q "$W/linux.img"
mkfs.ext4 -q -F -E offset=$((1050624 * 512)),lazy_itable_init=1 -L ubuntu "$W/linux.img" 100G
cp "$VARS" "$W/vars.fd"
start 7-install-new $(stick "$W/new.img") $(disk "$W/linux.img")
first_user; installer; install
check_disk "$W/linux.img" "nothing is wrong with the files on the disk"
put "$W/linux.img" fresh
start 8-fresh $(disk "$W/linux.img")
unlock; first_user
hears 'test: all done' "done"
off "it switches itself off"
assert_eq "it is the new version" "$NEWEST" "$(said 'build ')"
check_disk "$W/linux.img" "nothing is wrong with its files"
finish_tests
