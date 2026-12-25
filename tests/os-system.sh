#!/bin/bash
# All of OMG OS on one disk (tools/os/build_system.omg), started in QEMU.
#
# tests/os-boot.sh is about the kernel, with small programs made for it. Here
# the machine starts as it does for a person: /bin/init, the login service,
# the window server. Ada, the first user, chooses a name and a password and
# gets the shell of the desktop. Then she opens the launcher, starts a
# program, writes a line in the text editor and saves it. A script inside
# the machine (tests/os-system/inside.sh) waits for each of these, runs the
# test of the file commands and the compiler there, lets two programs play at
# once, and switches the machine off. What is on the disk afterwards is
# compared, and what its sound card has played.
#
# Without qemu-system-x86_64 only the disk is built, unless
# OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSS_W="$TMPDIR_TEST/os-system"
OSS_QEMU="${QEMU:-qemu-system-x86_64}"
OSS_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-90}"
mkdir -p "$OSS_W"

section "OMG OS: a disk with all of the system"

oss_image() {
    "$OMG_NATIVE" tools/os/image.omg "$@"
}

cat > "$OSS_W/small.toml" <<'EOF'
[programs]
"bin/one" = "tools/unix/echo.omg"
"tools/" = "tools/init/"
[links]
"bin/two" = "one"
[files]
"etc/readme" = "tools/init/README.md"
EOF
oss_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list "$OSS_W/small.toml" --size 24 \
    --add tests/unix/files.sh=extra "$OSS_W/small" 2>&1)
assert_eq "a disk is built from a list" "0" "$?"
assert_eq "it is as large as it should be" "$((24 * 1048576))" "$(wc -c < "$OSS_W/small.img" | tr -d ' ')"
assert_contains "nothing is wrong with it" "0 problems" "$(oss_image check "$OSS_W/small.img" 2>&1)"
for path in bin/one tools/init tools/service etc/readme extra; do
    oss_image get "$OSS_W/small.img" "$path" "$OSS_W/got" > /dev/null 2>&1 || echo "$path is missing"
done > "$OSS_W/missing"
assert_eq "everything from the list is on it" "" "$(cat "$OSS_W/missing")"
assert_contains "links too" "two -> one" "$(oss_image ls "$OSS_W/small.img" bin 2>&1)"

echo 'emit (' > "$OSS_W/bad.omg"
printf '[programs]\n"bin/bad" = "%s"\n[files]\n' "nosuch.omg" > "$OSS_W/bad.toml"
"$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list "$OSS_W/bad.toml" "$OSS_W/bad" > "$OSS_W/bad.out" 2>&1
assert_eq "a program that is not there is an error" "1 no" "$? $([ -e "$OSS_W/bad.img" ] && echo yes || echo no)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ] || ! command -v "$OSS_QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSS_QEMU was not found"
    else
        echo "  (the machine is not started: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

section "OMG OS: the whole system in QEMU"
trap '' PIPE

"$OMG_NATIVE" --build tests/sound/pattern.omg "$OSS_W/pattern" > /dev/null
"$OMG_NATIVE" --build tools/unix/sleep.omg "$OSS_W/sleep" > /dev/null
"$OMG_NATIVE" --build tests/os-system/as.omg "$OSS_W/as" > /dev/null
"$OMG_NATIVE" --build tests/desktop/hang.omg "$OSS_W/hang" > /dev/null
# A printer beside the machine, at a port that is free: 10.0.2.2 is this computer.
"$OMG_NATIVE" --build tests/print/printer.omg "$OSS_W/printer" > /dev/null
"$OMG_NATIVE" --build tests/print/raster.omg "$OSS_W/raster" > /dev/null
mkdir "$OSS_W/paper"
for ((oss_i = 0; oss_i < 20; oss_i++)); do
    oss_port=$((20000 + RANDOM % 20000))
    "$OSS_W/printer" "$oss_port" "$OSS_W/paper" office > "$OSS_W/printer.out" 2>&1 < /dev/null &
    OSS_PRINTER=$!
    for ((oss_j = 0; oss_j < 100; oss_j++)); do
        grep -q ready "$OSS_W/paper/log" 2> /dev/null && break 2
        kill -0 "$OSS_PRINTER" 2> /dev/null || break
        sleep 0.1
    done
done
echo "ipp://10.0.2.2:$oss_port/ipp/print" > "$OSS_W/address"
oss_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" \
    --add "$OSS_W/address=check/printer" --add "$OSS_W/pattern=check/pattern" --add "$OSS_W/sleep=check/sleep-long" --add "$OSS_W/as=check/as" --add "$OSS_W/hang=check/hang" --add tests/os-system/inside.sh=check/inside.sh --add tests/unix/files.sh=check/files.sh \
    --add tests/os-system/check.toml=etc/services/check.toml --add tests/os-system/desktop.toml=etc/services/desktop.toml \
    "$OSS_W/os" 2>&1)
assert_eq "the disk is built" "0" "$?"
[ -e "$OSS_W/os.img" ] || { echo "$oss_said" | tail -n 20; kill "$OSS_PRINTER"; end_suite; }

mkfifo "$OSS_W/monitor"

# oss_start <name> [options of QEMU...]: the machine with that disk
oss_start() {
    OSS_LOG="$OSS_W/$1.log"
    shift
    : > "$OSS_LOG"
    "$OSS_QEMU" -m 256M -display none -vga std -drive "format=raw,file=$OSS_W/os.img" "$@" \
        -serial "file:$OSS_LOG" -monitor stdio < "$OSS_W/monitor" > "$OSS_W/qemu.out" 2>&1 &
    OSS_PID=$!
    exec 9> "$OSS_W/monitor"
}

oss_quit() {
    kill -0 "$OSS_PID" 2> /dev/null && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$OSS_PID" 2> /dev/null
    # it is there for the first start only
    kill "$OSS_PRINTER" 2> /dev/null
    wait "$OSS_PRINTER" 2> /dev/null
}

# oss_until <word>: wait until the script inside says it
oss_until() {
    local i
    for ((i = 0; i < OSS_TIMEOUT * 10; i++)); do
        grep -q "test: $1" "$OSS_LOG" && return 0
        kill -0 "$OSS_PID" 2> /dev/null || return 1
        sleep 0.1
    done
    return 1
}

# oss_keys <key...>: press keys, by QEMU's names for them
oss_keys() {
    local key
    for key in "$@"; do
        echo "sendkey $key 20" 2> /dev/null >&9
        sleep 0.05
    done
}

# oss_check <word> <what>: did it get that far? If not, the rest is pointless
oss_check() {
    if oss_until "$1"; then
        pass "$2"
    else
        fail "$2" "$(tail -n 15 "$OSS_LOG" | tr -d '\r')"
        echo "screendump $OSS_W/screen.ppm" 2> /dev/null >&9
        sleep 1
        oss_quit
        end_suite
    fi
}

# A USB stick, as they are sold: one partition with FAT.
oss_stick=()
if command -v mkfs.fat > /dev/null && command -v mcopy > /dev/null && command -v sfdisk > /dev/null; then
    truncate -s 40M "$OSS_W/stick.img"
    echo '2048,,c' | sfdisk -q "$OSS_W/stick.img" > /dev/null
    mkfs.fat -F 32 -s 1 -n "ADAS STICK" --offset 2048 "$OSS_W/stick.img" 39936 > /dev/null 2>&1
    oss_stick=(-device "qemu-xhci,id=usb" -drive "if=none,id=stick,format=raw,file=$OSS_W/stick.img" -device "usb-storage,drive=stick,bus=usb.0")
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "dosfstools, mtools and fdisk are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is missing"
fi

# QEMU writes what the machine plays into a file.
oss_start bios "${oss_stick[@]}" -device intel-hda -device hda-output,audiodev=snd0 \
    -audiodev "wav,id=snd0,path=$OSS_W/heard.wav,out.frequency=48000"
oss_check login "a new system asks who uses it"
oss_keys a d a tab tab e n g i n e tab e n g i n e ret
oss_check desktop "the first user gets a desktop"
oss_keys meta_l
oss_check launcher "a key opens the launcher"
oss_keys s e t t ret
oss_check settings "a few letters and Enter start a program"
oss_check editor "the editor opens a file"
oss_keys w r i t t e n spc shift-h e r e ret ctrl-s
oss_check saved "what is typed there is saved"
oss_keys ctrl-p
oss_check printing "Ctrl+P opens the window for printing"
oss_check printed "and a printer in the network prints"
oss_keys esc
oss_keys f1
oss_check helped "F1 opens the page about the editor"
echo "screendump $OSS_W/help.ppm" 2> /dev/null >&9
oss_keys ctrl-q
oss_keys print
oss_check pictured "the key Print saves a picture"
oss_check terminal "a terminal opens"
oss_keys a d m i n ret
oss_check password "admin asks for the password"
oss_keys e n g i n e ret
oss_check root "and starts a shell as root"
oss_keys slash c h e c k slash s l e e p minus l o n g spc 9 9 9 ret
oss_check sleeping "a program runs there"
oss_keys ctrl-c i d spc shift-dot spc slash c h e c k slash r o o t ret e x i t ret
oss_check "ada again" "Ctrl+C stops it, and not the shell"
oss_check hang "a program opens a window"
oss_keys h x
oss_check silent "when it hangs, Ada is told"
oss_keys meta_l-m
oss_check asked "the logo key and M go to that message"
oss_keys tab
oss_check end "Tab goes to its buttons"
oss_keys ret
oss_check ended "and the program can be ended"
oss_check "end it" "all of that is done"
oss_keys ctrl-alt-backspace
for ((oss_i = 0; oss_i < 4; oss_i++)); do
    oss_keys ret w r i t e spc slash t y p e d spc x ret
done
oss_check done "Ctrl+Alt+Backspace leads to the login screen"

for ((oss_i = 0; oss_i < OSS_TIMEOUT * 10; oss_i++)); do
    kill -0 "$OSS_PID" 2> /dev/null || break
    sleep 0.1
done
if kill -0 "$OSS_PID" 2> /dev/null; then
    fail "poweroff switches the machine off" "it is still on"
else
    pass "poweroff switches the machine off"
fi
oss_quit

# oss_file <path>: what is in a file on the disk
oss_file() {
    rm -f "$OSS_W/got"
    oss_image get "$OSS_W/os.img" "$1" "$OSS_W/got" > /dev/null 2>&1
    cat "$OSS_W/got" 2> /dev/null
}

assert_contains "nothing is wrong with the disk" "0 problems" "$(oss_image check "$OSS_W/os.img" 2>&1)"
assert_eq "man knows the commands" "ls  Shows what is in a folder." "$(oss_file check/man)"
assert_contains "and what is typed on the way there is no command" "No such file" "$(oss_file check/typed)"
assert_eq "the file from the editor" "$(printf 'written Here\nfirst')" "$(oss_file home/ada/note.txt)"
assert_eq "it was found, and took the text" "Office: $(cat "$OSS_W/address")
request id is Office-1 (1 file(s))" "$(oss_file check/printers.out)"
assert_contains "the page has two lines at the top" "1 pages, iso_a4_210x297mm; ink from " "$("$OSS_W/raster" "$OSS_W/paper/1" 2>&1)"
assert_eq "the picture is of the whole screen, and hers" "1024x768 ada" \
    "$(oss_file check/screen.png | od -An -tu1 -j 16 -N 8 | awk '{ print $3 * 256 + $4 "x" $7 * 256 + $8 }') $(oss_file check/pictures | awk '{ print $3 }')"
assert_eq "the commands about files do what GNU's do on Linux" "" \
    "$(oss_file check/files.out | diff tests/unix/files.expected - | head -n 20)"
assert_eq "a program compiled on OMG OS runs there" "compiled here: 42" "$(oss_file check/hello.out)"
assert_eq "it says what it is" "OMG-OS" "$(oss_file check/uname.out)"
assert_eq "each program runs as who it should" \
    "ada:edit ada:omg-desktop ada:omg-shell ada:settings names:namesd root:init root:namesd root:omg-login sound:soundd" \
    "$(oss_file check/running | grep -v 'sys/\| ps$\| sh$\| as$' | sed 's/  */:/' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//')"
assert_eq "the service for names runs, and all programs ask it" "Others on the network find this computer as bare.local.
Name servers: 10.0.2.3
nameserver 127.0.0.53" "$(oss_file check/names)"
assert_eq "what somebody may not do" "$(cat tests/os-system/ada.expected)" "$(oss_file check/ada.out)"
# The rules, not how often each was used: QEMU lets in what this network says.
assert_eq "nobody can call it, until somebody may" "  1  in allow ping from network
  2  in allow udp 5353 from network
  3  in refuse
What no rule is about is allowed.
  1  in allow tcp 8080 from network
  2  in allow ping from network
  3  in allow udp 5353 from network
  4  in refuse
What no rule is about is allowed." "$(oss_file check/firewall | grep -E '^ +[0-9]+  (in|out) |^What' | sed -E 's/ +[0-9]+ times?$//')"
assert_eq "who the shell in the terminal was" "uid=0(root) gid=0(root) groups=0(root)" "$(oss_file check/root)"
if [ ${#oss_stick[@]} -gt 0 ]; then
    assert_eq "a USB stick is of who is logged in" "root ada" "$(oss_file check/stick | awk '{ print $3 }' | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "what she copies and moves there and back is whole" "-rw------- copied moved copy back secret x ada.txt copied" \
        "$(oss_file check/stick.out | sed 's/^\(-rw[^ ]*\) .*/\1/' | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "and she can write on it" "from Ada" "$(mcopy -n -i "$OSS_W/stick.img@@1M" ::/ada.txt - 2>&1)"
fi
assert_contains "she is told that the disk is nearly full" "MB of 52" "$(oss_file check/disk)"
assert_contains "the password is not in the file" "ada:\$6\$rounds=" "$(oss_file etc/shadow)"
assert_eq "the sound server knows two programs that play" "all 100 % 1 100 % pattern 2 100 % pattern" \
    "$(oss_file check/volumes | tr -s ' \t\n' ' ' | sed 's/ $//')"
# The first two seconds are the kernel's own chime, and silence after it.
{ head -c 44 "$OSS_W/heard.wav"; tail -c "+$((45 + 2 * 192000))" "$OSS_W/heard.wav"; } > "$OSS_W/played.wav"
assert_eq "both are heard" "low yes, high yes" "$("$OSS_W/pattern" most "$OSS_W/played.wav" 144000 96000)"
assert_contains "the kernel's messages are in a file" "RESULT PASS" "$(oss_file var/log/kernel.log)"
assert_eq "no program of the desktop has failed" "" "$(oss_file var/log/desktop.log | grep -i 'traceback\|error\|started again')"

section "OMG OS: the same disk again, from UEFI"

OSS_OVMF="${OMG_OS_OVMF:-}"
for file in /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd /usr/share/edk2/ovmf/OVMF.fd /usr/share/edk2/x64/OVMF.fd; do
    [ -z "$OSS_OVMF" ] && [ -f "$file" ] && OSS_OVMF="$file"
done
if [ -z "$OSS_OVMF" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "OVMF is installed" "OMG_OS_REQUIRE_QEMU is set and there is no OVMF.fd"
    else
        echo "  (skipped: OVMF is not installed)"
    fi
    end_suite
fi
"$OMG_NATIVE" --build tools/ssh/ssh.omg "$OSS_W/ssh" > /dev/null
for oss_i in 1 2 3 4 5; do
    oss_port=$((20000 + RANDOM % 20000))
    oss_start uefi -bios "$OSS_OVMF" -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$oss_port-:22" -device virtio-net-pci,netdev=n0
    sleep 0.5
    kill -0 "$OSS_PID" 2> /dev/null && break
done
oss_check "note: written Here" "what was saved is there after a restart"
oss_check login "now it asks for a password"
oss_keys e n g i n e ret
oss_check desktop "the desktop comes up there too"
# SSH was off, and somebody inside has turned it on and told the firewall.
oss_until "sshd: "
sed -n "s/.*test: sshd: \([^ ]* [^ ]*\).*/[127.0.0.1]:$oss_port \1/p" "$OSS_LOG" | tr -d '\r' > "$OSS_W/known"
printf '#!/bin/sh\necho engine\n' > "$OSS_W/password"
chmod +x "$OSS_W/password"
assert_eq "she logs in over the network with the same password" "uid=1000(ada) /home/ada note.txt" \
    "$(SSH_ASKPASS="$OSS_W/password" SSH_ASKPASS_REQUIRE=force within 60 "$OSS_W/ssh" -F none -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$OSS_W/known" \
        -p "$oss_port" ada@127.0.0.1 'id | cut -d" " -f1; pwd; ls note.txt' < /dev/null 2>&1 | tr '\n' ' ' | sed 's/ $//')"
oss_quit
